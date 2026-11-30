import SwiftUI
import UIKit
import UniformTypeIdentifiers

// Share a resume or cover letter as a Word document, a PDF, or text (DocExport makes the files).
// The files are made only when the student picks one, in a temporary folder.

struct ShareDocumentMenu<Label: View>: View {
    /// The document as the app's plain text (CareerStore.resumePlainText, a cover letter's text…).
    let text: String
    /// Names the file, like "Resume - Payly".
    let title: String
    let isResume: Bool
    @ViewBuilder var label: () -> Label

    var body: some View {
        Menu {
            ShareLink(item: DocumentFile(text: text, title: title, isResume: isResume, kind: .word),
                      preview: SharePreview(DocExport.fileName(title, ext: "docx"))) {
                SwiftUI.Label("Word document (.docx)", systemImage: "doc.richtext")
            }
            ShareLink(item: DocumentFile(text: text, title: title, isResume: isResume, kind: .pdf),
                      preview: SharePreview(DocExport.fileName(title, ext: "pdf"))) {
                SwiftUI.Label("PDF", systemImage: "doc")
            }
            ShareLink(item: text, subject: Text(title)) {
                SwiftUI.Label("Text", systemImage: "text.alignleft")
            }
            Button {
                UIPasteboard.general.string = text
            } label: {
                SwiftUI.Label("Copy text", systemImage: "doc.on.doc")
            }
        } label: {
            label()
        }
    }
}

struct DocumentFile: Transferable {
    enum Kind { case word, pdf }
    let text: String
    let title: String
    let isResume: Bool
    let kind: Kind

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: UTType("org.openxmlformats.wordprocessingml.document") ?? .data) { file in
            SentTransferredFile(try await file.write(.word))
        }
        .exportingCondition { $0.kind == .word }
        FileRepresentation(exportedContentType: .pdf) { file in
            SentTransferredFile(try await file.write(.pdf))
        }
        .exportingCondition { $0.kind == .pdf }
    }

    @MainActor
    private func write(_ kind: Kind) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Share-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(DocExport.fileName(title, ext: kind == .word ? "docx" : "pdf"))
        let data = kind == .word ? DocExport.docx(text, isResume: isResume) : Self.pdf(DocExport.html(text, isResume: isResume))
        try data.write(to: url, options: .completeFileProtection)
        return url
    }

    /// US Letter pages with 0.75-inch margins, from the HTML (so long documents break into pages).
    @MainActor
    static func pdf(_ html: String) -> Data {
        let page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let renderer = UIPrintPageRenderer()
        renderer.addPrintFormatter(UIMarkupTextPrintFormatter(markupText: html), startingAtPageAt: 0)
        renderer.setValue(page, forKey: "paperRect")
        renderer.setValue(page.insetBy(dx: 54, dy: 54), forKey: "printableRect")
        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, page, nil)
        for i in 0..<max(renderer.numberOfPages, 1) {
            UIGraphicsBeginPDFPage()
            renderer.drawPage(at: i, in: UIGraphicsGetPDFContextBounds())
        }
        UIGraphicsEndPDFContext()
        return data as Data
    }
}
