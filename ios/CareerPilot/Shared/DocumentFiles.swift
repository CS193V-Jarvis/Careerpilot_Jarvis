import SwiftUI
import UIKit
import UniformTypeIdentifiers

// Share a resume or cover letter as a Word document, a PDF, or text (DocExport lays them out).
// The files are made only when the student picks one, in a temporary folder.

enum ShareableDocument: Equatable {
    case resume(ResumeDoc)
    case letter(LetterDoc)

    var plainText: String {
        switch self {
        case .resume(let doc): doc.plainText
        case .letter(let letter): letter.body
        }
    }
}

struct ShareDocumentMenu<Label: View>: View {
    let document: ShareableDocument
    /// Names the file, like "Resume - Ana Lee - Payly".
    let title: String
    @ViewBuilder var label: () -> Label

    /// Says whether the resume fits on one page as it is, or how many lines are left out to make it fit.
    private var fitNote: String {
        guard case .resume(let doc) = document else { return "Cover letter, ready to send" }
        let dropped = DocExport.fit(doc).layout.dropped
        return dropped == 0 ? "One page, standard layout"
            : "One page: \(dropped) line\(dropped == 1 ? "" : "s") left out to fit. Use fewer lines to choose which."
    }

    var body: some View {
        Menu {
            Section(fitNote) {
            ShareLink(item: DocumentFile(document: document, title: title, kind: .word),
                      preview: SharePreview(DocExport.fileName(title, ext: "docx"))) {
                SwiftUI.Label("Word document (.docx)", systemImage: "doc.richtext")
            }
            ShareLink(item: DocumentFile(document: document, title: title, kind: .pdf),
                      preview: SharePreview(DocExport.fileName(title, ext: "pdf"))) {
                SwiftUI.Label("PDF", systemImage: "doc")
            }
            ShareLink(item: document.plainText, subject: Text(title)) {
                SwiftUI.Label("Text", systemImage: "text.alignleft")
            }
            Button {
                UIPasteboard.general.string = document.plainText
            } label: {
                SwiftUI.Label("Copy text", systemImage: "doc.on.doc")
            }
            }
        } label: {
            label()
        }
    }
}

struct DocumentFile: Transferable {
    enum Kind { case word, pdf }
    let document: ShareableDocument
    let title: String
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
        try Self.data(document, kind).write(to: url, options: .completeFileProtection)
        return url
    }

    @MainActor
    static func data(_ document: ShareableDocument, _ kind: Kind) -> Data {
        switch (document, kind) {
        case (.resume(let doc), .word):
            let fitted = DocExport.fit(doc)
            return DocExport.docx(fitted.doc, layout: fitted.layout)
        case (.resume(let doc), .pdf):
            return resumePDF(doc).data
        case (.letter(let letter), .word):
            return DocExport.docx(letter)
        case (.letter(let letter), .pdf):
            return pdf(DocExport.html(letter), margin: 72).data
        }
    }

    /// The resume's PDF on one page: the estimate's layout first, then tighter ones (and the
    /// longest entries' last bullets) until the real rendering is one page.
    @MainActor
    static func resumePDF(_ doc: ResumeDoc) -> (data: Data, pages: Int, layout: DocExport.Layout) {
        var (fitted, layout) = DocExport.fit(doc)
        var result = pdf(DocExport.html(fitted, layout: layout), margin: layout.margin)
        var tries = 0
        while result.pages > 1 && tries < 30 {
            tries += 1
            let all = DocExport.layouts
            if let i = all.firstIndex(where: { $0.fontSize == layout.fontSize && $0.margin == layout.margin }), i + 1 < all.count {
                layout = DocExport.Layout(fontSize: all[i + 1].fontSize, margin: all[i + 1].margin, dropped: layout.dropped)
            } else if let (g, e) = longestEntry(fitted) {
                fitted.groups[g].entries[e].bullets.removeLast()
                layout.dropped += 1
            } else {
                break
            }
            result = pdf(DocExport.html(fitted, layout: layout), margin: layout.margin)
        }
        return (result.data, result.pages, layout)
    }

    private static func longestEntry(_ doc: ResumeDoc) -> (Int, Int)? {
        var best: (Int, Int, Int)?
        for (g, group) in doc.groups.enumerated() {
            for (e, entry) in group.entries.enumerated() where entry.bullets.count > 1 {
                if best == nil || entry.bullets.count >= best!.2 { best = (g, e, entry.bullets.count) }
            }
        }
        return best.map { ($0.0, $0.1) }
    }

    /// US Letter pages from HTML, with the given margins (points).
    @MainActor
    static func pdf(_ html: String, margin: Double) -> (data: Data, pages: Int) {
        let page = CGRect(x: 0, y: 0, width: DocExport.pageWidth, height: DocExport.pageHeight)
        let renderer = UIPrintPageRenderer()
        renderer.addPrintFormatter(UIMarkupTextPrintFormatter(markupText: html), startingAtPageAt: 0)
        renderer.setValue(page, forKey: "paperRect")
        renderer.setValue(page.insetBy(dx: margin, dy: margin), forKey: "printableRect")
        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, page, nil)
        let pages = max(renderer.numberOfPages, 1)
        for i in 0..<pages {
            UIGraphicsBeginPDFPage()
            renderer.drawPage(at: i, in: UIGraphicsGetPDFContextBounds())
        }
        UIGraphicsEndPDFContext()
        return (data as Data, pages)
    }
}
