import Foundation
import PDFKit
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import Vision
import VisionKit

// Getting the text out of a resume, on the phone (nothing is uploaded):
// - PDF: its text. A scanned PDF (just pictures of pages) is read with Vision's text recognition.
// - A photo or screenshot of a resume: Vision text recognition.
// - Text or RTF files: as they are.
// - Word or Pages files can't be read on iPhone; the message says how to save one as a PDF.
// - The camera: Apple's document scanner (DocumentScanner below), then text recognition.

enum ResumeText {
    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    /// The file types the picker offers.
    static let fileTypes: [UTType] = [.pdf, .image, .plainText, .rtf] + ["docx", "doc", "pages"].compactMap {
        UTType(filenameExtension: $0)
    }

    /// Text from a file the student picked.
    static func from(file url: URL) async throws -> String {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let ext = url.pathExtension.lowercased()
        let type = UTType(filenameExtension: ext)

        if ["doc", "docx", "pages"].contains(ext) {
            throw Failure(message: "Word and Pages files can’t be read on iPhone. Open it, then Share → Send a copy → PDF (or Print → Save as PDF), and choose the PDF.")
        }
        if type?.conforms(to: .pdf) == true {
            return try await fromPDF(url)
        }
        if type?.conforms(to: .image) == true {
            guard let data = try? Data(contentsOf: url), let image = UIImage(data: data)?.cgImage else {
                throw Failure(message: "Couldn’t open that picture. Try another, or take a new photo with Scan.")
            }
            return try await recognize([image])
        }
        if type?.conforms(to: .rtf) == true,
           let text = try? NSAttributedString(url: url, options: [.documentType: NSAttributedString.DocumentType.rtf],
                                              documentAttributes: nil).string {
            return try enough(text)
        }
        if let text = try? String(contentsOf: url, encoding: .utf8) {
            return try enough(text)
        }
        throw Failure(message: "Couldn’t read that file. Choose a PDF, a photo of your resume, or paste the text.")
    }

    static func fromPDF(_ url: URL) async throws -> String {
        guard let document = PDFDocument(url: url) else {
            throw Failure(message: "Couldn’t open that PDF. If it has a password, remove it and try again.")
        }
        let text = document.string ?? ""
        if text.trimmingCharacters(in: .whitespacesAndNewlines).count >= 80 { return text }
        // A scanned PDF (pictures of pages, no text): read the first few pages like photos.
        var pages: [CGImage] = []
        for i in 0..<min(document.pageCount, 4) {
            guard let page = document.page(at: i) else { continue }
            let bounds = page.bounds(for: .mediaBox)
            let scale = 2000 / max(bounds.width, bounds.height, 1)
            let picture = page.thumbnail(of: CGSize(width: bounds.width * scale, height: bounds.height * scale), for: .mediaBox)
            if let image = picture.cgImage { pages.append(image) }
        }
        guard !pages.isEmpty else { throw Failure(message: "That PDF looks empty.") }
        return try await recognize(pages)
    }

    /// Reads the text in pictures of pages (Vision, on the phone), in reading order.
    static func recognize(_ pages: [CGImage]) async throws -> String {
        let text = try await Task.detached(priority: .userInitiated) { () throws -> String in
            var out: [String] = []
            for page in pages {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.usesLanguageCorrection = true
                try VNImageRequestHandler(cgImage: page, options: [:]).perform([request])
                out += (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            }
            return out.joined(separator: "\n")
        }.value
        guard text.trimmingCharacters(in: .whitespacesAndNewlines).count >= 40 else {
            throw Failure(message: "Couldn’t find much text. Try again in good light with the whole page in view, or choose the PDF.")
        }
        return text
    }

    static func enough(_ text: String) throws -> String {
        guard text.trimmingCharacters(in: .whitespacesAndNewlines).count >= 40 else {
            throw Failure(message: "That’s too short to be a resume. Paste or choose the whole thing.")
        }
        return text
    }
}

/// Apple's document scanner: finds the page edges, straightens it and keeps it sharp.
/// Not on the simulator (no camera); `isAvailable` says whether to show it.
struct DocumentScanner: UIViewControllerRepresentable {
    let onScan: ([CGImage]) -> Void
    let onCancel: () -> Void

    static var isAvailable: Bool { VNDocumentCameraViewController.isSupported }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let parent: DocumentScanner
        init(_ parent: DocumentScanner) { self.parent = parent }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFinishWith scan: VNDocumentCameraScan) {
            let pages = (0..<min(scan.pageCount, 4)).compactMap { scan.imageOfPage(at: $0).cgImage }
            parent.onScan(pages)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.onCancel()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            parent.onCancel()
        }
    }
}
