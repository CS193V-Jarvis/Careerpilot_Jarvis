import Foundation

// Makes the files a student shares: a resume or cover letter as a Word document (.docx), or as HTML
// that DocumentFiles prints to PDF. Foundation only, so the store checks can test it.
//
// The resume follows the standard one-page layout recruiters expect: the name centered at the top,
// a contact line, then Summary, Education, Experience, Projects, Leadership & Activities, and
// Skills, with each place in bold, the role in italics, and bullets under it. It always fits on one
// US Letter page: the font and margins shrink first, and only then are the last bullets of the
// longest entries left out (the student is told how many).

/// A resume, ready to lay out. CareerStore.resumeDoc builds it from the master or a tailored resume.
struct ResumeDoc: Equatable {
    struct School: Equatable {
        var name: String
        var detail: String
        var date: String
        var bullets: [String] = []
    }
    struct Entry: Equatable {
        /// The organization ("StudyLoop (class project)"); empty if the line had none.
        var org: String
        /// The role ("Product Lead").
        var role: String
        var bullets: [String]
    }
    struct Group: Equatable {
        var title: String
        var entries: [Entry]
    }
    struct LabeledLine: Equatable {
        var label: String
        var value: String
    }

    var name: String
    var contact: String
    var summary: String
    var education: [School]
    var groups: [Group]
    var skills: [LabeledLine]

    /// Sorts the resume's lines (grouped by "Role, Organization" headings) into the standard sections.
    static func make(name: String, contact: String, summary: String, education: [School],
                     lines: [(section: String, text: String)]) -> ResumeDoc {
        var order: [String] = []
        var bySection: [String: [String]] = [:]
        for line in lines {
            let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }
            if bySection[line.section] == nil { order.append(line.section) }
            bySection[line.section, default: []].append(text)
        }
        var schools = education
        var groups: [String: [Entry]] = [:]
        var skills: [LabeledLine] = []
        for section in order {
            let texts = bySection[section] ?? []
            switch kind(of: section) {
            case .skills:
                let items = texts.flatMap { $0.components(separatedBy: CharacterSet(charactersIn: "·•;")) }
                    .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                skills.append(LabeledLine(label: section, value: items.joined(separator: ", ")))
            case .education:
                if schools.isEmpty { schools.append(School(name: section, detail: "", date: "")) }
                schools[0].bullets += texts
            case .group(let title):
                // A section named just "Projects" or "Work experience" has no job title of its own.
                let generic = ["experience", "work experience", "professional experience", "employment", "work",
                               "projects", "project", "leadership", "activities", "leadership & activities",
                               "leadership and activities", "volunteering", "volunteer experience", "extracurriculars"]
                let (role, org) = generic.contains(section.lowercased().trimmingCharacters(in: .whitespaces)) ? ("", "") : splitHeading(section)
                groups[title, default: []].append(Entry(org: org, role: role, bullets: texts))
            }
        }
        let ordered = groupOrder.compactMap { title in groups[title].map { Group(title: title, entries: $0) } }
        return ResumeDoc(name: name, contact: contact, summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
                         education: schools, groups: ordered, skills: skills)
    }

    static let groupOrder = ["Experience", "Projects", "Leadership & Activities"]

    private enum Kind { case skills, education, group(String) }

    private static func kind(of section: String) -> Kind {
        let s = section.lowercased()
        let words = ["skill", "language", "interest", "certification", "tools", "technologies", "awards", "honors"]
        // "Skills", "Languages", "Technical skills"… but not a role like "Language Tutor, …".
        if !s.contains(","), words.contains(where: { s.contains($0) }) { return .skills }
        if s == "education" || s.hasPrefix("education ") { return .education }
        if s.contains("project") { return .group("Projects") }
        let leadership = ["volunteer", "leadership", "club", "president", "captain", "organizer", "activities",
                          "student government", "mentor", "society", "association", "council", "chair"]
        if leadership.contains(where: { s.contains($0) }) { return .group("Leadership & Activities") }
        return .group("Experience")
    }

    /// "Product Lead, StudyLoop (class project)" → ("Product Lead", "StudyLoop (class project)").
    static func splitHeading(_ section: String) -> (role: String, org: String) {
        for separator in [", ", " at ", " — ", " – ", " - ", " | "] {
            if let range = section.range(of: separator) {
                let role = section[..<range.lowerBound].trimmingCharacters(in: .whitespaces)
                let org = section[range.upperBound...].trimmingCharacters(in: .whitespaces)
                if !role.isEmpty && !org.isEmpty { return (role, org) }
            }
        }
        return (section, "")
    }

    /// The same resume as plain text, in the same order (for "Text" and "Copy text").
    var plainText: String {
        var parts: [String] = [name]
        if !contact.isEmpty { parts.append(contact) }
        if !summary.isEmpty { parts += ["", "SUMMARY", summary] }
        if !education.isEmpty {
            parts += ["", "EDUCATION"]
            for school in education {
                parts.append([school.name, school.date].filter { !$0.isEmpty }.joined(separator: " — "))
                if !school.detail.isEmpty { parts.append(school.detail) }
                parts += school.bullets.map { "• " + $0 }
            }
        }
        for group in groups {
            parts += ["", group.title.uppercased()]
            for entry in group.entries {
                let head = [entry.org, entry.role].filter { !$0.isEmpty }.joined(separator: " — ")
                if !head.isEmpty { parts.append(head) }
                parts += entry.bullets.map { "• " + $0 }
            }
        }
        if !skills.isEmpty {
            parts += ["", "SKILLS"]
            parts += skills.map { DocExport.showsLabel($0, in: self) ? "\($0.label): \($0.value)" : $0.value }
        }
        return parts.joined(separator: "\n")
    }
}

/// A cover letter: the student's name and contact line at the top, the date, then the letter.
struct LetterDoc: Equatable {
    var name: String
    var contact: String
    var date: String
    var body: String

    var paragraphs: [String] {
        body.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }
    }
}

enum DocExport {
    // MARK: Fitting on one page

    /// Font size and margins (points) for one page, and how many bullets were left out to fit.
    struct Layout: Equatable {
        var fontSize: Double
        var margin: Double
        var dropped: Int = 0
        var nameSize: Double { fontSize + 8 }
    }

    static let pageWidth = 612.0, pageHeight = 792.0
    /// From roomiest to tightest. 10pt and half-inch margins are the smallest that still read well.
    static let layouts: [Layout] = [
        Layout(fontSize: 11, margin: 54), Layout(fontSize: 10.5, margin: 50), Layout(fontSize: 10.5, margin: 43),
        Layout(fontSize: 10, margin: 40), Layout(fontSize: 10, margin: 36),
    ]

    /// The roomiest layout that fits on one page; if none does, the tightest one with the last
    /// bullets of the longest entries left out (never an entry's only bullet).
    static func fit(_ doc: ResumeDoc) -> (doc: ResumeDoc, layout: Layout) {
        for layout in layouts where estimatedHeight(doc, layout) <= usableHeight(layout) {
            return (doc, layout)
        }
        var layout = layouts.last!
        var doc = doc
        while estimatedHeight(doc, layout) > usableHeight(layout) {
            // The entry with the most bullets loses its last one.
            var best: (g: Int, e: Int, count: Int)?
            for (g, group) in doc.groups.enumerated() {
                for (e, entry) in group.entries.enumerated() where entry.bullets.count > 1 {
                    if best == nil || entry.bullets.count >= best!.count { best = (g, e, entry.bullets.count) }
                }
            }
            guard let best else { break }
            doc.groups[best.g].entries[best.e].bullets.removeLast()
            layout.dropped += 1
        }
        return (doc, layout)
    }

    static func usableHeight(_ layout: Layout) -> Double { pageHeight - 2 * layout.margin }

    /// A careful (slightly high) estimate of the resume's height in points, for Arial/Helvetica.
    static func estimatedHeight(_ doc: ResumeDoc, _ layout: Layout) -> Double {
        let size = layout.fontSize
        let line = size * 1.2
        let width = pageWidth - 2 * layout.margin
        func lines(_ text: String, indent: Double = 0, size s: Double? = nil) -> Double {
            let charWidth = (s ?? size) * 0.53
            let perLine = max(1, Int((width - indent) / charWidth))
            return Double(max(1, Int((Double(text.count) / Double(perLine)).rounded(.up))))
        }
        var h = layout.nameSize * 1.25 + 2
        if !doc.contact.isEmpty { h += lines(doc.contact) * line }
        func heading() { h += size * 1.25 + 10 + 3 }
        if !doc.summary.isEmpty { heading(); h += lines(doc.summary) * line }
        if !doc.education.isEmpty {
            heading()
            for school in doc.education {
                h += line + 2
                if !school.detail.isEmpty { h += line }
                for b in school.bullets { h += lines(b, indent: 14) * line + 1 }
            }
        }
        for group in doc.groups {
            heading()
            for entry in group.entries {
                h += lines(entry.org + " — " + entry.role) * line + 4
                for b in entry.bullets { h += lines(b, indent: 14) * line + 1 }
            }
        }
        if !doc.skills.isEmpty {
            heading()
            for s in doc.skills { h += lines(s.label + ": " + s.value) * line + 1 }
        }
        return h * 1.04
    }

    /// A safe file name, like "Resume - Ana Lee - Payly.docx".
    static func fileName(_ title: String, ext: String) -> String {
        let bad = CharacterSet(charactersIn: "/\\:?%*|\"<>").union(.newlines).union(.controlCharacters)
        let clean = title.components(separatedBy: bad).joined(separator: " ")
            .split(separator: " ").joined(separator: " ")
            .trimmingCharacters(in: CharacterSet(charactersIn: " -"))
        return String((clean.isEmpty ? "Document" : clean).prefix(80)) + "." + ext
    }

    // MARK: Word

    static func docx(_ doc: ResumeDoc, layout: Layout) -> Data {
        let size = Int((layout.fontSize * 2).rounded())
        let textWidth = Int((pageWidth - 2 * layout.margin) * 20)
        var body = ""
        func p(_ runs: String, align: String? = nil, before: Int = 0, after: Int = 0, indent: Bool = false,
               border: Bool = false) {
            var props = "<w:spacing w:before=\"\(before)\" w:after=\"\(after)\" w:line=\"240\" w:lineRule=\"auto\"/>"
            if let align { props += "<w:jc w:val=\"\(align)\"/>" }
            // A real Word bullet list (numbering.xml), which every reader shows the same way.
            if indent { props += "<w:numPr><w:ilvl w:val=\"0\"/><w:numId w:val=\"1\"/></w:numPr><w:ind w:left=\"300\" w:hanging=\"220\"/>" }
            if border { props += "<w:pBdr><w:bottom w:val=\"single\" w:sz=\"6\" w:space=\"1\" w:color=\"000000\"/></w:pBdr>" }
            body += "<w:p><w:pPr>\(props)</w:pPr>\(runs)</w:p>"
        }
        func heading(_ title: String) { p(run(title.uppercased(), bold: true, size: size + 1), before: 200, after: 60, border: true) }
        func bullet(_ text: String) { p(run(text), after: 20, indent: true) }

        p(run(doc.name, bold: true, size: Int(layout.nameSize * 2)), align: "center", after: 40)
        if !doc.contact.isEmpty { p(run(doc.contact), align: "center", after: 0) }
        if !doc.summary.isEmpty { heading("Summary"); p(run(doc.summary)) }
        if !doc.education.isEmpty {
            heading("Education")
            for school in doc.education {
                body += twoColumns(run(school.name, bold: true), run(school.date), width: textWidth)
                if !school.detail.isEmpty { p(run(school.detail, italic: true)) }
                school.bullets.forEach(bullet)
            }
        }
        for group in doc.groups {
            heading(group.title)
            for entry in group.entries {
                if !entry.role.isEmpty || !entry.org.isEmpty {
                    let head = entry.org.isEmpty ? run(entry.role, bold: true)
                        : run(entry.org, bold: true) + run(" — ") + run(entry.role, italic: true)
                    p(head, before: 80, after: 20)
                }
                entry.bullets.forEach(bullet)
            }
        }
        if !doc.skills.isEmpty {
            heading("Skills")
            for s in doc.skills { p((showsLabel(s, in: doc) ? run(s.label + ": ", bold: true) : "") + run(s.value), after: 20) }
        }
        return package(body: body, size: size, margin: Int(layout.margin * 20))
    }

    static func docx(_ letter: LetterDoc) -> Data {
        var body = "<w:p><w:pPr><w:spacing w:after=\"0\"/></w:pPr>\(run(letter.name, bold: true, size: 28))</w:p>"
        if !letter.contact.isEmpty { body += "<w:p><w:pPr><w:spacing w:after=\"0\"/></w:pPr>\(run(letter.contact))</w:p>" }
        body += "<w:p><w:pPr><w:spacing w:before=\"240\" w:after=\"240\"/></w:pPr>\(run(letter.date))</w:p>"
        for paragraph in letter.paragraphs {
            body += paragraph.isEmpty ? "<w:p><w:pPr><w:spacing w:after=\"0\"/></w:pPr></w:p>"
                : "<w:p><w:pPr><w:spacing w:after=\"0\"/></w:pPr>\(run(paragraph))</w:p>"
        }
        return package(body: body, size: 22, margin: 1440)
    }

    /// "Skills: …" under a SKILLS heading says it twice; a lone "Skills" line goes without its label.
    static func showsLabel(_ line: ResumeDoc.LabeledLine, in doc: ResumeDoc) -> Bool {
        !(doc.skills.count == 1 && line.label.lowercased() == "skills")
    }

    /// One table row, no borders: `left` on the left, `right` flush right.
    private static func twoColumns(_ left: String, _ right: String, width: Int) -> String {
        let rightWidth = 2400
        func cell(_ w: Int, _ content: String, align: String) -> String {
            "<w:tc><w:tcPr><w:tcW w:w=\"\(w)\" w:type=\"dxa\"/></w:tcPr><w:p><w:pPr><w:spacing w:before=\"40\" w:after=\"0\"/><w:jc w:val=\"\(align)\"/></w:pPr>\(content)</w:p></w:tc>"
        }
        let none = "<w:top w:val=\"nil\"/><w:left w:val=\"nil\"/><w:bottom w:val=\"nil\"/><w:right w:val=\"nil\"/><w:insideH w:val=\"nil\"/><w:insideV w:val=\"nil\"/>"
        return "<w:tbl><w:tblPr><w:tblW w:w=\"\(width)\" w:type=\"dxa\"/><w:tblBorders>\(none)</w:tblBorders><w:tblLayout w:type=\"fixed\"/><w:tblCellMar><w:left w:w=\"0\" w:type=\"dxa\"/><w:right w:w=\"0\" w:type=\"dxa\"/></w:tblCellMar></w:tblPr><w:tblGrid><w:gridCol w:w=\"\(width - rightWidth)\"/><w:gridCol w:w=\"\(rightWidth)\"/></w:tblGrid><w:tr>"
            + cell(width - rightWidth, left, align: "left") + cell(rightWidth, right, align: "right") + "</w:tr></w:tbl>"
    }

    private static func run(_ s: String, bold: Bool = false, italic: Bool = false, size: Int? = nil) -> String {
        // The font on every run too: some readers (Quick Look, older Pages) skip the document default.
        var props = "<w:rFonts w:ascii=\"Arial\" w:hAnsi=\"Arial\" w:cs=\"Arial\"/>"
        if bold { props += "<w:b/>" }
        if italic { props += "<w:i/>" }
        if let size { props += "<w:sz w:val=\"\(size)\"/>" }
        let text = "<w:t xml:space=\"preserve\">\(xml(s))</w:t>"
        return "<w:r><w:rPr>\(props)</w:rPr>\(text)</w:r>"
    }

    private static func package(body: String, size: Int, margin: Int) -> Data {
        let document = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>\(body)<w:sectPr><w:pgSz w:w="12240" w:h="15840"/><w:pgMar w:top="\(margin)" w:right="\(margin)" w:bottom="\(margin)" w:left="\(margin)" w:header="360" w:footer="360" w:gutter="0"/></w:sectPr></w:body></w:document>
        """
        let styles = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Arial" w:hAnsi="Arial" w:cs="Arial" w:eastAsia="Arial"/><w:sz w:val="\(size)"/><w:szCs w:val="\(size)"/><w:lang w:val="en-US"/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:spacing w:after="0" w:line="240" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults><w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style></w:styles>
        """
        let numbering = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <w:numbering xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:abstractNum w:abstractNumId="0"><w:multiLevelType w:val="singleLevel"/><w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="bullet"/><w:lvlText w:val="•"/><w:lvlJc w:val="left"/><w:pPr><w:ind w:left="300" w:hanging="220"/></w:pPr><w:rPr><w:rFonts w:ascii="Arial" w:hAnsi="Arial"/></w:rPr></w:lvl></w:abstractNum><w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num></w:numbering>
        """
        // Marks it as a current Word document, so Word doesn't open it in Compatibility Mode.
        let settings = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <w:settings xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:compat><w:compatSetting w:name="compatibilityMode" w:uri="http://schemas.microsoft.com/office/word" w:val="15"/></w:compat></w:settings>
        """
        let types = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/><Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/><Override PartName="/word/settings.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.settings+xml"/><Override PartName="/word/numbering.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.numbering+xml"/></Types>
        """
        let rels = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>
        """
        let docRels = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/numbering" Target="numbering.xml"/><Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/settings" Target="settings.xml"/></Relationships>
        """
        return Zip.stored([
            ("[Content_Types].xml", Data(types.utf8)),
            ("_rels/.rels", Data(rels.utf8)),
            ("word/_rels/document.xml.rels", Data(docRels.utf8)),
            ("word/styles.xml", Data(styles.utf8)),
            ("word/numbering.xml", Data(numbering.utf8)),
            ("word/settings.xml", Data(settings.utf8)),
            ("word/document.xml", Data(document.utf8)),
        ])
    }

    // MARK: HTML (printed to PDF)

    /// The page's margins are set by the PDF printer (DocumentFiles), not here.
    static func html(_ doc: ResumeDoc, layout: Layout) -> String {
        var b = "<div class=name>\(xml(doc.name))</div>"
        if !doc.contact.isEmpty { b += "<div class=contact>\(xml(doc.contact))</div>" }
        func bullets(_ items: [String]) -> String {
            items.isEmpty ? "" : "<ul>" + items.map { "<li>\(xml($0))</li>" }.joined() + "</ul>"
        }
        if !doc.summary.isEmpty { b += "<h2>Summary</h2><p>\(xml(doc.summary))</p>" }
        if !doc.education.isEmpty {
            b += "<h2>Education</h2>"
            for s in doc.education {
                b += "<table class=row><tr><td><b>\(xml(s.name))</b></td><td class=date>\(xml(s.date))</td></tr></table>"
                if !s.detail.isEmpty { b += "<div><i>\(xml(s.detail))</i></div>" }
                b += bullets(s.bullets)
            }
        }
        for g in doc.groups {
            b += "<h2>\(xml(g.title))</h2>"
            for e in g.entries {
                if !e.org.isEmpty {
                    b += "<div class=entry><b>\(xml(e.org))</b> — <i>\(xml(e.role))</i></div>"
                } else if !e.role.isEmpty {
                    b += "<div class=entry><b>\(xml(e.role))</b></div>"
                }
                b += bullets(e.bullets)
            }
        }
        if !doc.skills.isEmpty {
            b += "<h2>Skills</h2>" + doc.skills.map { s in
                "<div class=skill>" + (showsLabel(s, in: doc) ? "<b>\(xml(s.label)):</b> " : "") + "\(xml(s.value))</div>"
            }.joined()
        }
        let s = layout.fontSize
        return """
        <html><head><meta charset="utf-8"><style>
        body { font-family: Helvetica, Arial, sans-serif; font-size: \(s)pt; line-height: 1.2; color: #000; margin: 0; }
        .name { font-size: \(layout.nameSize)pt; font-weight: bold; text-align: center; margin-bottom: 2pt; }
        .contact { text-align: center; }
        h2 { font-size: \(s + 0.5)pt; text-transform: uppercase; letter-spacing: 0.4pt; border-bottom: 0.75pt solid #000;
             margin: 10pt 0 3pt; padding-bottom: 1pt; }
        p { margin: 0; } .entry { margin-top: 4pt; } .skill { margin-bottom: 1pt; }
        table.row { width: 100%; border-collapse: collapse; margin-top: 2pt; } table.row td { padding: 0; font-size: \(s)pt; }
        td.date { text-align: right; white-space: nowrap; }
        ul { margin: 0; padding-left: 14pt; } li { margin-bottom: 1pt; }
        </style></head><body>\(b)</body></html>
        """
    }

    static func html(_ letter: LetterDoc) -> String {
        var b = "<div class=name>\(xml(letter.name))</div>"
        if !letter.contact.isEmpty { b += "<div>\(xml(letter.contact))</div>" }
        b += "<p class=date>\(xml(letter.date))</p>"
        b += letter.paragraphs.map { $0.isEmpty ? "<div class=gap></div>" : "<div>\(xml($0))</div>" }.joined()
        return """
        <html><head><meta charset="utf-8"><style>
        body { font-family: Helvetica, Arial, sans-serif; font-size: 11pt; line-height: 1.3; color: #000; margin: 0; }
        .name { font-size: 14pt; font-weight: bold; } .date { margin: 14pt 0; } .gap { height: 11pt; }
        </style></head><body>\(b)</body></html>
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
