import Foundation

// Turns a resume or cover letter (the app's plain-text form) into a Word document (.docx) or HTML
// (which DocumentFiles prints to PDF). Plain text in, so every document the app makes can be shared
// this way. Foundation only, so the store checks can test it.
//
// How the text is read: the first line of a resume is the name (a title); a line in CAPITALS is a
// section heading; a line starting "• " is a bullet; anything else is a paragraph. A cover letter is
// all paragraphs.

enum DocExport {
    enum Block: Equatable {
        case title(String), heading(String), bullet(String), paragraph(String)
    }

    static func blocks(_ text: String, isResume: Bool) -> [Block] {
        var out: [Block] = []
        var paragraph: [String] = []
        func flush() {
            if !paragraph.isEmpty { out.append(.paragraph(paragraph.joined(separator: " "))) }
            paragraph = []
        }
        for raw in text.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { flush(); continue }
            if isResume {
                if out.isEmpty && paragraph.isEmpty { out.append(.title(line)); continue }
                if line.hasPrefix("• ") || line.hasPrefix("- ") {
                    flush(); out.append(.bullet(String(line.dropFirst(2)))); continue
                }
                if line.count <= 40, line == line.uppercased(), line.contains(where: \.isLetter) {
                    flush(); out.append(.heading(line)); continue
                }
            }
            // The app never wraps lines, so each line is its own paragraph ("Dear …," and the
            // sign-off stay on their own lines).
            flush(); out.append(.paragraph(line))
        }
        flush()
        return out
    }

    /// A safe file name, like "Resume - Payly.docx".
    static func fileName(_ title: String, ext: String) -> String {
        let bad = CharacterSet(charactersIn: "/\\:?%*|\"<>").union(.newlines).union(.controlCharacters)
        let clean = title.components(separatedBy: bad).joined(separator: " ")
            .split(separator: " ").joined(separator: " ")
        return String((clean.isEmpty ? "Document" : clean).prefix(80)) + "." + ext
    }

    // MARK: Word

    static func docx(_ text: String, isResume: Bool) -> Data {
        let body = blocks(text, isResume: isResume).map(paragraphXML).joined()
        let document = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>\(body)<w:sectPr><w:pgSz w:w="12240" w:h="15840"/><w:pgMar w:top="1080" w:right="1080" w:bottom="1080" w:left="1080" w:header="720" w:footer="720" w:gutter="0"/></w:sectPr></w:body></w:document>
        """
        let styles = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri"/><w:sz w:val="22"/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:spacing w:after="120" w:line="264" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults></w:styles>
        """
        let types = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/><Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/></Types>
        """
        let rels = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>
        """
        let docRels = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>
        """
        return Zip.stored([
            ("[Content_Types].xml", Data(types.utf8)),
            ("_rels/.rels", Data(rels.utf8)),
            ("word/_rels/document.xml.rels", Data(docRels.utf8)),
            ("word/styles.xml", Data(styles.utf8)),
            ("word/document.xml", Data(document.utf8)),
        ])
    }

    private static func paragraphXML(_ block: Block) -> String {
        func run(_ s: String, bold: Bool = false, size: Int? = nil, caps: Bool = false) -> String {
            var props = ""
            if bold { props += "<w:b/>" }
            if caps { props += "<w:caps/>" }
            if let size { props += "<w:sz w:val=\"\(size)\"/>" }
            return "<w:r>\(props.isEmpty ? "" : "<w:rPr>\(props)</w:rPr>")<w:t xml:space=\"preserve\">\(xml(s))</w:t></w:r>"
        }
        switch block {
        case .title(let s):
            return "<w:p><w:pPr><w:spacing w:after=\"60\"/></w:pPr>\(run(s, bold: true, size: 36))</w:p>"
        case .heading(let s):
            return "<w:p><w:pPr><w:spacing w:before=\"240\" w:after=\"80\"/><w:pBdr><w:bottom w:val=\"single\" w:sz=\"6\" w:space=\"1\" w:color=\"999999\"/></w:pBdr></w:pPr>\(run(s, bold: true, size: 24, caps: true))</w:p>"
        case .bullet(let s):
            return "<w:p><w:pPr><w:spacing w:after=\"60\"/><w:ind w:left=\"360\" w:hanging=\"360\"/></w:pPr>\(run("•\t"))\(run(s))</w:p>"
        case .paragraph(let s):
            return "<w:p>\(run(s))</w:p>"
        }
    }

    // MARK: HTML (for PDF)

    static func html(_ text: String, isResume: Bool) -> String {
        var body = ""
        var inList = false
        for block in blocks(text, isResume: isResume) {
            if case .bullet = block {} else if inList { body += "</ul>"; inList = false }
            switch block {
            case .title(let s): body += "<h1>\(xml(s))</h1>"
            case .heading(let s): body += "<h2>\(xml(s))</h2>"
            case .bullet(let s):
                if !inList { body += "<ul>"; inList = true }
                body += "<li>\(xml(s))</li>"
            case .paragraph(let s): body += "<p>\(xml(s))</p>"
            }
        }
        if inList { body += "</ul>" }
        return """
        <html><head><meta charset="utf-8"><style>
        body { font-family: -apple-system, Helvetica, Arial, sans-serif; font-size: 11pt; line-height: 1.35; color: #111; }
        h1 { font-size: 20pt; margin: 0 0 4pt; }
        h2 { font-size: 11.5pt; letter-spacing: 0.5pt; border-bottom: 1px solid #999; margin: 14pt 0 5pt; padding-bottom: 2pt; }
        p { margin: 0 0 7pt; } ul { margin: 0 0 6pt; padding-left: 16pt; } li { margin-bottom: 3pt; }
        </style></head><body>\(body)</body></html>
        """
    }

    static func xml(_ s: String) -> String {
        var out = ""
        for scalar in s.unicodeScalars {
            switch scalar {
            case "&": out += "&amp;"
            case "<": out += "&lt;"
            case ">": out += "&gt;"
            case "\"": out += "&quot;"
            case "'": out += "&apos;"
            default:
                // XML 1.0 can't hold most control characters.
                if scalar.value < 0x20 && scalar != "\t" { continue }
                out.unicodeScalars.append(scalar)
            }
        }
        return out
    }
}

/// A minimal zip writer (files stored, not compressed): enough for a .docx.
enum Zip {
    static func stored(_ files: [(name: String, data: Data)]) -> Data {
        var out = Data()
        var central = Data()
        for file in files {
            let name = Data(file.name.utf8)
            let crc = crc32(file.data)
            let offset = UInt32(out.count)
            var local = Data()
            local.append(le32(0x04034b50)); local.append(le16(20)); local.append(le16(0x0800)) // UTF-8 names
            local.append(le16(0)); local.append(le16(0)); local.append(le16(0x21)) // stored; time; date (1980-01-01)
            local.append(le32(crc)); local.append(le32(UInt32(file.data.count))); local.append(le32(UInt32(file.data.count)))
            local.append(le16(UInt16(name.count))); local.append(le16(0))
            out.append(local); out.append(name); out.append(file.data)

            central.append(le32(0x02014b50)); central.append(le16(20)); central.append(le16(20)); central.append(le16(0x0800))
            central.append(le16(0)); central.append(le16(0)); central.append(le16(0x21))
            central.append(le32(crc)); central.append(le32(UInt32(file.data.count))); central.append(le32(UInt32(file.data.count)))
            central.append(le16(UInt16(name.count))); central.append(le16(0)); central.append(le16(0))
            central.append(le16(0)); central.append(le16(0)); central.append(le32(0)); central.append(le32(offset))
            central.append(name)
        }
        let centralOffset = UInt32(out.count)
        out.append(central)
        out.append(le32(0x06054b50)); out.append(le16(0)); out.append(le16(0))
        out.append(le16(UInt16(files.count))); out.append(le16(UInt16(files.count)))
        out.append(le32(UInt32(central.count))); out.append(le32(centralOffset)); out.append(le16(0))
        return out
    }

    private static let table: [UInt32] = (0..<256).map { n in
        var c = UInt32(n)
        for _ in 0..<8 { c = c & 1 == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1 }
        return c
    }

    static func crc32(_ data: Data) -> UInt32 {
        var c: UInt32 = 0xFFFFFFFF
        for byte in data { c = table[Int((c ^ UInt32(byte)) & 0xFF)] ^ (c >> 8) }
        return c ^ 0xFFFFFFFF
    }

    private static func le16(_ v: UInt16) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0) } }
    private static func le32(_ v: UInt32) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0) } }
}
