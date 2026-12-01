import Foundation

// Reads a resume's text without AI, so "Build my profile from my resume" works on every iPhone,
// with or without Apple Intelligence. (When Apple Intelligence is on, ResumeAI.swift adds smarter
// suggestions on top; ResumeFindings.swift merges the two.)
//
// Resumes are written in many ways, so this looks for what nearly all of them share:
// - Section headings: Education, Experience, Skills, Projects, Leadership… (also LinkedIn's PDF:
//   Top Skills, Summary, Experience, Education).
// - Education: the degree ("B.S. in Computer Science", "Bachelor of Arts - BA, Economics"), the
//   school, and the graduation year ("Expected May 2027", "2023 - 2027").
// - Skills: the Skills section's lists ("Languages: Python, Java"), plus well-known tools named
//   anywhere (Excel, Figma, SQL…).
// - Job titles: short lines in Experience with a title word (Intern, Analyst, Engineer, Tutor…).
// - Each job's or project's header: the short plain lines right above its bullets (often the
//   organization and place, then the role and dates), whatever words they use, so a header is never
//   mistaken for a bullet (#194). Places and dates are left out of the header.
// - Places: "City, ST" (or a full state name), and "Remote".
// - Interest areas: the same keywords the jobs server uses (AreaKeywords.swift), plus the major.
//
// It never keeps names, emails, phone numbers or links. Everything here is plain Foundation, so
// `npm run resume:check` compiles and tests it on sample resumes (ios/scripts/resume_check).

struct Bullet: Equatable {
    var text: String
    /// The job it was written under ("" for projects and activities).
    var title = ""
    var organization = ""
    /// The header line it was under, as written (without dates), like "StudyLoop, product lead".
    /// Set even when no job title was recognized in it, so every experience keeps its own section (#194).
    var header = ""
}

struct ParsedResume: Equatable {
    var education = Education()
    /// Job titles held, in the order written (usually newest first).
    var titles: [String] = []
    /// Where they worked, in the same order as `titles` when known.
    var organizations: [String] = []
    var skills: [String] = []
    var locations: [String] = []
    /// InterestCatalog ids, best match first.
    var areaIDs: [String] = []
    /// Experience and project bullets, for draft interview stories, with the job they belong to.
    var bullets: [Bullet] = []
    /// Whether any section headings were found (if not, the whole text was searched).
    var foundSections = false
}

enum ResumeParser {
    enum Section { case header, summary, education, experience, projects, skills, languages, activities, other }

    // MARK: - Reading

    static func parse(_ raw: String, now: Date = .now) -> ParsedResume {
        let lines = raw.replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n")
            .map { $0.replacingOccurrences(of: "\u{00A0}", with: " ").trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        var sections: [Section: [String]] = [:]
        var current = Section.header
        var found = false
        var inlineSkills: [String] = []
        for line in lines {
            if let heading = heading(line) {
                current = heading
                found = true
                continue
            }
            // "Skills: Python, SQL" or "Languages: Spanish" on one line, anywhere.
            if let rest = inlineSkillList(line) {
                inlineSkills += rest
                if current == .skills { continue }
            }
            // A Languages list holds only languages ("Spanish (Native or Bilingual)"). In LinkedIn's PDF
            // the person's name, headline and city come right after it, so anything else ends the list.
            if current == .languages {
                if isLanguageLine(line) { sections[.skills, default: []].append(line); continue }
                current = .header
            }
            sections[current, default: []].append(line)
        }

        var result = ParsedResume()
        result.foundSections = found
        let all = lines
        let education = found ? (sections[.education] ?? []) : all
        result.education = parseEducation(education.isEmpty ? all : education, now: now)

        let jobs = found ? (sections[.experience] ?? []) : all
        let (titles, organizations) = parseTitles(jobs)
        result.titles = titles
        result.organizations = organizations
        result.bullets = parseBullets(jobs, titles: titles, organizations: organizations)
            // Each section on its own, so a job's header doesn't carry into the next section (#194).
            + parseBullets(sections[.activities] ?? [], titles: [], organizations: [], fallback: "Activities")
            + parseBullets(sections[.projects] ?? [], titles: [], organizations: [], fallback: "Projects")

        result.skills = parseSkills(section: sections[.skills] ?? [], inline: inlineSkills, fullText: all.joined(separator: "\n"))
        result.locations = parseLocations(all)
        result.areaIDs = parseAreas(titles: titles, field: result.education.field, skills: result.skills,
                                    text: all.joined(separator: " "))
        return result
    }

    // MARK: - Sections

    static func heading(_ line: String) -> Section? {
        let letters = line.trimmingCharacters(in: CharacterSet(charactersIn: ":•-–—|*#").union(.whitespaces))
        guard !letters.isEmpty, letters.count <= 40, letters.rangeOfCharacter(from: .decimalDigits) == nil,
              letters.split(separator: " ").count <= 5, !letters.hasSuffix(".") else { return nil }
        let l = letters.lowercased().replacingOccurrences(of: "&", with: "and")
        let isCaps = letters == letters.uppercased() && letters.rangeOfCharacter(from: .letters) != nil
        // Words that make a short line a heading, from most to least specific.
        let rules: [(String, Section)] = [
            ("volunteer", .activities), ("leadership", .activities), ("activities", .activities),
            ("involvement", .activities), ("extracurricular", .activities),
            ("education", .education), ("academic background", .education),
            ("skill", .skills), ("technologies", .skills), ("technical", .skills), ("tools", .skills),
            ("languages", .languages), ("certification", .other), ("licenses", .other),
            ("experience", .experience), ("employment", .experience), ("work history", .experience),
            ("internships", .experience),
            ("project", .projects),
            ("summary", .summary), ("about", .summary), ("profile", .summary), ("objective", .summary),
            ("honors", .other), ("awards", .other), ("publications", .other), ("interests", .other),
            ("hobbies", .other), ("references", .other), ("coursework", .other), ("contact", .header),
        ]
        for (word, section) in rules where l.contains(word) {
            // A plain-case line must be just the heading ("Work Experience"), not a sentence.
            if isCaps || l.split(separator: " ").count <= 3 { return section }
        }
        return nil
    }

    static let spokenLanguages = ["English", "Spanish", "French", "Mandarin", "Chinese", "Cantonese", "Korean",
        "Japanese", "Hindi", "Urdu", "Bengali", "Punjabi", "Arabic", "Portuguese", "German", "Italian", "Vietnamese",
        "Tagalog", "Russian", "Farsi", "Persian", "Hebrew", "Turkish", "Polish", "Ukrainian", "Greek", "Swahili",
        "Amharic", "Somali", "Haitian Creole", "Gujarati", "Tamil", "Telugu", "Thai", "Indonesian", "Dutch",
        "American Sign Language", "ASL", "Latin"]

    static func isLanguageLine(_ line: String) -> Bool {
        let l = line.lowercased()
        return spokenLanguages.contains { l.hasPrefix($0.lowercased()) }
            || ["proficiency", "native", "fluent", "bilingual", "conversational"].contains { l.contains($0) }
    }

    /// "Skills: A, B" / "Languages - A, B" → [A, B]. Nil if the line isn't a list like that.
    static func inlineSkillList(_ line: String) -> [String]? {
        let lower = line.lowercased()
        let labels = ["skills", "technical skills", "languages", "programming languages", "tools", "software",
                      "technologies", "frameworks", "top skills", "certifications", "interests"]
        for label in labels where lower.hasPrefix(label) {
            let rest = line.dropFirst(label.count).trimmingCharacters(in: .whitespaces)
            guard let first = rest.first, ":-–—".contains(first) else { continue }
            if label == "interests" { return [] } // hobbies, not skills
            return splitList(String(rest.dropFirst()))
        }
        return nil
    }

    // MARK: - Education

    static func parseEducation(_ lines: [String], now: Date) -> Education {
        var education = Education()
        // The first entry: up to the second school name (people list their current school first).
        var entry: [String] = []
        var schools = 0
        for line in lines {
            if isSchoolLine(line) {
                schools += 1
                if schools == 2 { break }
            }
            entry.append(line)
        }
        if entry.isEmpty { entry = Array(lines.prefix(6)) }
        let text = entry.joined(separator: "\n")
        let lower = text.lowercased()

        education.school = entry.first(where: isSchoolLine).map(cleanSchool) ?? ""
        education.field = parseField(text)
        let (year, label) = parseGraduation(text)
        education.graduation = label

        // The level: what the first entry says, earliest mention first.
        let levels: [(String, Education.Level)] = [
            ("ph.d", .grad), ("phd", .grad), ("doctor of", .grad), ("master", .grad), ("m.s.", .grad),
            ("m.a.", .grad), ("mba", .grad), ("m.eng", .grad), ("graduate student", .grad), ("j.d.", .grad),
            ("community college", .communityCollege), ("associate of", .communityCollege), ("a.a.", .communityCollege),
            ("bootcamp", .bootcamp), ("boot camp", .bootcamp), ("certificate program", .bootcamp), ("nanodegree", .bootcamp),
            ("bachelor", .undergrad), ("b.s.", .undergrad), ("b.a.", .undergrad), ("b.sc", .undergrad),
            ("undergraduate", .undergrad), ("class of", .undergrad),
            ("high school", .highSchool),
        ]
        var best: (index: String.Index, level: Education.Level)?
        for (word, level) in levels {
            if let r = lower.range(of: word), best == nil || r.lowerBound < best!.index { best = (r.lowerBound, level) }
        }
        // Short degree names on their own ("BS in", "BA, Economics").
        if best == nil, firstMatch(#"\b(BS|BA|BSE|BEng)\b"#, in: text) != nil { best = (lower.startIndex, .undergrad) }
        if best == nil, firstMatch(#"\b(MS|MA|MPH|MEng)\b"#, in: text) != nil { best = (lower.startIndex, .grad) }
        if best == nil, !education.field.isEmpty,
           ["freshman", "sophomore", "junior", "senior", "undergrad"].contains(where: { lower.contains($0) }) {
            best = (lower.startIndex, .undergrad)
        }
        if best == nil, !education.school.isEmpty {
            let s = education.school.lowercased()
            best = (lower.startIndex, s.contains("high school") ? .highSchool
                    : s.contains("community college") ? .communityCollege : .undergrad)
        }
        education.level = best?.level

        // Finished school already (a past year, not "Expected"): they're not in school now.
        let expected = lower.contains("expected") || lower.contains("anticipated") || lower.contains("present")
            || lower.contains("class of") || lower.contains("candidate")
        let thisYear = Calendar(identifier: .gregorian).component(.year, from: now)
        if let year, year < thisYear, !expected, education.level != nil {
            education.level = .notInSchool
            education.field = ""
        }
        return education
    }

    static func isSchoolLine(_ line: String) -> Bool {
        let l = line.lowercased()
        return ["university", "college", "institute of", "school", "academy", "bootcamp", "polytechnic"]
            .contains { l.contains($0) } && !l.hasPrefix("•") && line.split(separator: " ").count <= 12
    }

    static func cleanSchool(_ line: String) -> String {
        var s = line
        for sep in [" | ", " — ", " – ", " - ", ",", "("] {
            if let r = s.range(of: sep), s.distance(from: s.startIndex, to: r.lowerBound) > 3 {
                s = String(s[..<r.lowerBound])
            }
        }
        s = stripDates(s)
        return String(s.trimmingCharacters(in: .whitespaces.union(.punctuationCharacters)).prefix(80))
    }

    static func parseField(_ text: String) -> String {
        let patterns = [
            // "Bachelor of Science - BS, Computer Science" (LinkedIn) / "Bachelor of Arts in Economics"
            #"(?:Bachelor|Master|Associate|Doctor)(?:'s|’s)?(?:\s+of\s+(?:Science|Arts|Engineering|Business Administration|Fine Arts|Applied Science|Philosophy))?\s*(?:[-–—]\s*[A-Z]{2,5}\.?)?\s*(?:,|in|:|[-–—])?\s+([A-Z][A-Za-z&'’ ]{2,60})"#,
            // "B.S. in Computer Science" / "BA, Economics" / "MS Data Science"
            #"\b(?:B\.?S\.?E?|B\.?A\.?|B\.?Sc\.?|B\.?Eng|M\.?S\.?|M\.?A\.?|MBA|MPH|M\.?Eng|Ph\.?D\.?|A\.?A\.?|A\.?S\.?)(?:\s+(?:in|of)|,|:|\s*[-–—])\s*([A-Z][A-Za-z&'’ ]{2,60})"#,
            #"(?:Major(?:ing)?(?:\s+in)?|Concentration|Field of [Ss]tudy|Program)\s*[:\-–]?\s*([A-Z][A-Za-z&'’ ]{2,60})"#,
            // Pasted sentences: "I'm studying Mechanical Engineering at Georgia Tech"
            #"(?i:studying|majoring in|major in|degree in)\s+([A-Z][A-Za-z&'’]+(?:\s+[A-Z&][A-Za-z&'’]*){0,4})"#,
        ]
        for pattern in patterns {
            for match in allMatches(pattern, in: text) {
                guard let raw = match.last else { continue }
                var f = raw
                for stop in [",", " | ", " at ", " Minor", " minor", " GPA", " with ", " Expected", " expected", " Class", " and Minor",
                             " Honors", " Graduat", " May ", " June ", " Dec", " Aug", "\n"] {
                    if let r = f.range(of: stop) { f = String(f[..<r.lowerBound]) }
                }
                f = stripDates(f).trimmingCharacters(in: .whitespaces.union(.punctuationCharacters))
                let words = f.split(separator: " ")
                let generic: Set<String> = ["Science", "Arts", "Engineering", "Degree", "Candidate", "Student", "Program"]
                if f.count >= 3, words.count <= 6, !generic.contains(f) { return String(f.prefix(60)) }
            }
        }
        return ""
    }

    static let months = ["january", "february", "march", "april", "may", "june", "july", "august",
                         "september", "october", "november", "december"]

    /// The graduation year and how to show it ("May 2027" or "2027").
    static func parseGraduation(_ text: String) -> (Int?, String) {
        // Prefer "Expected May 2027" / "Class of 2027" / "Graduation: June 2026".
        let cue = #"(?i)(?:expected|anticipated|graduat(?:ion|ing|e)|class of)\s*:?\s*((?:jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\.?\s+)?((?:19|20)\d\d)"#
        if let m = firstMatch(cue, in: text), let year = Int(m[2]) {
            return (year, label(month: m[1], year: year))
        }
        // Otherwise the latest year in the entry ("2023 - 2027", "Sep 2022 – Jun 2026").
        let any = #"(?i)((?:jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\.?\s+)?((?:19|20)\d\d)"#
        var best: (Int, String)?
        for m in allMatches(any, in: text) {
            guard let year = Int(m[2]), year >= 1980, year <= 2040 else { continue }
            if best == nil || year >= best!.0 { best = (year, label(month: m[1], year: year)) }
        }
        return best.map { ($0.0, $0.1) } ?? (nil, "")
    }

    private static func label(month: String, year: Int) -> String {
        let m = month.trimmingCharacters(in: .whitespaces.union(.punctuationCharacters)).lowercased()
        guard m.count >= 3, let full = months.first(where: { $0.hasPrefix(String(m.prefix(3))) }) else { return "\(year)" }
        return "\(full.prefix(1).uppercased())\(full.dropFirst()) \(year)"
    }

    // MARK: - Experience

    static let titleWords = ["intern", "internship", "engineer", "developer", "analyst", "assistant", "associate",
        "manager", "coordinator", "designer", "researcher", "scientist", "consultant", "specialist", "lead",
        "tutor", "teacher", "instructor", "fellow", "representative", "technician", "officer", "director",
        "president", "founder", "co-founder", "volunteer", "ambassador", "editor", "writer", "mentor",
        "counselor", "cashier", "server", "barista", "administrator", "strategist", "organizer", "captain",
        "chair", "apprentice", "advisor", "producer", "reporter", "paralegal", "nurse", "scribe", "trainer",
        "programmer", "architect", "planner", "accountant", "auditor", "clerk", "receptionist", "lifeguard"]

    static func parseTitles(_ lines: [String]) -> ([String], [String]) {
        var titles: [String] = []
        var organizations: [String] = []
        for (i, raw) in lines.enumerated() where !isBullet(raw) {
            // Not the wrapped rest of a bullet ("…each with a representative profile" isn't a job title).
            if raw.first?.isLowercase == true || (i > 0 && isLongUnfinishedBullet(lines[i - 1])) { continue }
            let line = raw.replacingOccurrences(of: #"\([^)]*\)"#, with: "", options: .regularExpression)
            guard line.split(separator: " ").count <= 22 else { continue }
            let parts = splitHeader(line)
            guard let titlePart = parts.first(where: { hasTitleWord($0) }) else { continue }
            let title = cleanTitle(titlePart)
            guard title.count >= 3, title.split(separator: " ").count <= 7,
                  !titles.contains(where: { $0.caseInsensitiveCompare(title) == .orderedSame }) else { continue }
            titles.append(title)
            // The organization: another part of the same line, or the line just above (LinkedIn).
            var org = parts.first { $0 != titlePart && !isDateOrPlace($0) && !$0.isEmpty }
            if org == nil, i > 0, !isBullet(lines[i - 1]), !hasTitleWord(lines[i - 1]), !isDateOrPlace(lines[i - 1]),
               lines[i - 1].split(separator: " ").count <= 6 {
                org = lines[i - 1]
            }
            organizations.append(org.map { String(stripDates($0).trimmingCharacters(in: .whitespaces.union(.punctuationCharacters)).prefix(60)) } ?? "")
            if titles.count == 6 { break }
        }
        return (titles, organizations)
    }

    static func hasTitleWord(_ text: String) -> Bool {
        let words = Set(wordList(text))
        return titleWords.contains { words.contains($0) }
    }

    /// "Data Analyst Intern | Acme Corp | Jun 2025 – Aug 2025" → its parts.
    static func splitHeader(_ line: String) -> [String] {
        var parts = [line]
        for sep in [" | ", " — ", " – ", " - ", " at ", " @ ", ", ", "\t", "  "] {
            parts = parts.flatMap { $0.components(separatedBy: sep) }
        }
        return parts.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    static func cleanTitle(_ text: String) -> String {
        var t = stripDates(text)
        if let r = t.range(of: "(") { t = String(t[..<r.lowerBound]) }
        t = t.trimmingCharacters(in: .whitespaces.union(.punctuationCharacters))
        // Title Case for ALL CAPS titles.
        if t == t.uppercased() { t = t.capitalized }
        return String(t.prefix(60))
    }

    static func isDateOrPlace(_ text: String) -> Bool {
        let l = text.lowercased()
        if firstMatch(#"(19|20)\d\d"#, in: text) != nil || l.contains("present") { return true }
        if months.contains(where: { l.hasPrefix(String($0.prefix(3))) }) && text.count < 25 { return true }
        if firstMatch(#"^[A-Z][a-zA-Z .]+,?\s+[A-Z]{2}$"#, in: text) != nil { return true }
        return l == "remote" || l.hasSuffix(" remote")
    }

    static func isBullet(_ line: String) -> Bool {
        guard let c = line.first else { return false }
        return "•●▪◦‣∙·*-–—►➢✓".contains(c)
    }

    // MARK: Headers (#194)
    //
    // A job's or project's header is the block of short plain lines right above its bullets: often the
    // organization and place on one line, then the role and dates on the next. Places and dates are
    // left out of the header, which reads role first: "Research Assistant, Center for Brain Imaging".

    /// A place on its own: "Stanford, CA", "Lyon, France" (a city, then a state code or one word).
    static let placePattern = #"^[A-Z][\p{L}.'’ -]{0,30},\s*([A-Z]{2}|[A-Z][\p{L}.'’-]+)$"#

    /// The columns of a line: split where a resume template puts a big gap (2+ spaces or a tab), and
    /// at " | " and " · ".
    static func segments(_ line: String) -> [String] {
        line.replacingOccurrences(of: #"\s{2,}|\t"#, with: " | ", options: .regularExpression)
            .replacingOccurrences(of: " · ", with: " | ")
            .components(separatedBy: " | ")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// A column that's only dates or places ("Jul 2026–present", "Lyon, France + Troy, MI", "Remote").
    static func isMeta(_ segment: String) -> Bool {
        let t = segment.trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "|·—–-,")))
        if t.isEmpty || isDateOrPlace(t) { return true }
        let pieces = t.components(separatedBy: " + ").map { $0.trimmingCharacters(in: .whitespaces) }
        return pieces.allSatisfy { $0.split(separator: " ").count <= 4 && firstMatch(placePattern, in: $0) != nil }
    }

    /// A line that's only dates and places, like "Jun 2025 – Aug 2025" or "Palo Alto, CA · Remote".
    static func isDateOrPlaceOnly(_ line: String) -> Bool {
        let parts = segments(line)
        return !parts.isEmpty && parts.allSatisfy(isMeta)
    }

    /// One header line without its dates and places: "Research Assistant  Jul 2026–present" → "Research Assistant".
    static func cleanHeader(_ line: String) -> String {
        let kept = segments(line).filter { !isMeta($0) }
        let trim = CharacterSet.whitespaces.union(CharacterSet(charactersIn: "|·—–-,"))
        return kept.joined(separator: " · ").trimmingCharacters(in: trim)
    }

    /// Longest header kept (ResumeBullet.section uses the same limit).
    static let maxHeader = 100

    /// Cut at a word, so a long header doesn't end mid-word ("…campus study ap").
    static func shortened(_ text: String, to limit: Int) -> String {
        guard text.count > limit else { return text }
        let cut = String(text.prefix(limit))
        guard let space = cut.lastIndex(of: " ") else { return cut }
        return String(cut[..<space]).trimmingCharacters(in: .whitespaces.union(.punctuationCharacters))
    }

    /// The header block starting at line `i`, if there is one: up to 3 short plain lines (plus any
    /// dates-or-place lines) with a bullet right after. Not a sentence ("…."), a lead-in ("Duties:"),
    /// or the lowercase rest of a wrapped bullet.
    static func headerBlock(at i: Int, in lines: [String]) -> Range<Int>? {
        var j = i
        var textLines = 0
        while j < lines.count, !isBullet(lines[j]) {
            let line = lines[j]
            if isDateOrPlaceOnly(line) { j += 1; continue }
            guard textLines < 3, line.split(separator: " ").count <= 16, !line.hasSuffix("."), !line.hasSuffix(":"),
                  let first = line.first, !first.isLowercase else { return nil }
            textLines += 1
            j += 1
        }
        return textLines > 0 && j < lines.count && isBullet(lines[j]) ? i..<j : nil
    }

    /// A block's header as shown on the resume page: the line with the role first, then the rest
    /// ("Dance Teacher + Founder, Westside Dance Studio + Riverside Arts Club").
    static func header(of block: ArraySlice<String>) -> String {
        let texts = block.map(cleanHeader).filter { !$0.isEmpty }
        let roles = texts.filter { hasTitleWord($0) }
        let ordered = roles.isEmpty ? texts : roles + texts.filter { !hasTitleWord($0) }
        return shortened(ordered.joined(separator: ", "), to: maxHeader)
    }

    /// A bullet that ran to the edge of the page without finishing its sentence, so the next line is
    /// its continuation ("…new to the area, using" / "Claude API to suggest…"), even when that line starts with a capital.
    static func isLongUnfinishedBullet(_ line: String) -> Bool {
        guard isBullet(line), line.count >= 90, let end = line.trimmingCharacters(in: .whitespaces).last else { return false }
        return !".!?)”\"".contains(end)
    }

    /// Lines kept on the resume page are at most this long, cut at a word (ResumeBullet uses the same limit).
    static let maxLine = 240

    /// Which of the job titles found (parseTitles) this line names, if any.
    static func titleIndex(of raw: String, titles: [String]) -> Int? {
        guard !isBullet(raw) else { return nil }
        let line = raw.replacingOccurrences(of: #"\([^)]*\)"#, with: "", options: .regularExpression)
        return splitHeader(line).compactMap { part -> Int? in
            guard hasTitleWord(part) else { return nil }
            let t = cleanTitle(part)
            return titles.firstIndex { $0.caseInsensitiveCompare(t) == .orderedSame }
        }.first
    }

    /// Bullets (and long sentences that aren't a header), each with the job or project above it.
    /// A bullet that a PDF wrapped onto the next line is joined back together. `fallback` is the header
    /// for bullets before any header ("Projects" for a Projects section).
    static func parseBullets(_ lines: [String], titles: [String], organizations: [String], fallback: String = "") -> [Bullet] {
        var out: [Bullet] = []
        var job = -1
        var header = fallback
        var lastWasBullet = false
        var i = 0
        func join(_ raw: String) {
            guard var last = out.popLast() else { return }
            last.text = shortened(last.text + " " + raw, to: maxLine)
            out.append(last)
        }
        while i < lines.count {
            let raw = lines[i]
            defer { i += 1 }
            // The rest of a bullet the PDF wrapped onto the next line, starting lowercase. Checked first:
            // it often sits right above the next bullet, like a header would.
            if !isBullet(raw), lastWasBullet, let first = raw.first, first.isLowercase, !out.isEmpty {
                join(raw)
                continue
            }
            // The rest of a long bullet that ran to the edge of the page, even starting with a capital,
            // as long as it isn't a header with its own dates or place ("Claude API to suggest…" under "…using").
            if !isBullet(raw), i > 0, isLongUnfinishedBullet(lines[i - 1]), !out.isEmpty,
               firstMatch(#"(19|20)\d\d"#, in: raw) == nil, segments(raw).allSatisfy({ !isMeta($0) }),
               !(i + 1 < lines.count && isDateOrPlaceOnly(lines[i + 1])) {
                join(raw)
                continue
            }
            if let block = headerBlock(at: i, in: lines) {
                header = self.header(of: lines[block])
                job = lines[block].lazy.compactMap { titleIndex(of: $0, titles: titles) }.first ?? -1
                lastWasBullet = false
                i = block.upperBound - 1
                continue
            }
            // A job's header line with no bullets below it (a resume written in sentences).
            if let index = titleIndex(of: raw, titles: titles) {
                job = index
                header = self.header(of: [raw])
                lastWasBullet = false
                continue
            }
            // A short wrapped part that starts with a capital ("Calculus II"), under a bullet that hadn't
            // finished its sentence. Before the place check: "Calculus II" looks like "Fremont CA". A line
            // with a year is a date, not a wrapped part.
            if !isBullet(raw), lastWasBullet, raw.split(separator: " ").count <= 8, firstMatch(#"(19|20)\d\d"#, in: raw) == nil,
               let previous = out.last?.text, let end = previous.last, !".!?".contains(end) {
                join(raw)
                continue
            }
            if isDateOrPlaceOnly(raw) { lastWasBullet = false; continue }
            let text = raw.trimmingCharacters(in: CharacterSet(charactersIn: "•●▪◦‣∙·*-–—►➢✓ "))
            let sentence = !isBullet(raw) && raw.split(separator: " ").count >= 8 && !raw.contains("|")
                && firstMatch(#"(19|20)\d\d"#, in: raw) == nil
            guard isBullet(raw) || sentence, text.split(separator: " ").count >= 6 else { lastWasBullet = false; continue }
            out.append(Bullet(text: shortened(text, to: maxLine),
                              title: titles[safe: job] ?? "", organization: organizations[safe: job] ?? "",
                              header: header))
            lastWasBullet = isBullet(raw)
        }
        return out
    }

    // MARK: - Skills

    /// Well-known tools and skills, matched anywhere in the text with their usual spelling.
    /// Short or ambiguous ones (C, R, Go, Word) only count inside a Skills section.
    static let knownSkills = [
        "Python", "Java", "JavaScript", "TypeScript", "Swift", "SwiftUI", "Kotlin", "C++", "C#", "Rust", "Ruby",
        "PHP", "SQL", "MySQL", "PostgreSQL", "MongoDB", "HTML", "CSS", "React", "React Native", "Angular",
        "Vue", "Node.js", "Express", "Django", "Flask", "Spring", "GraphQL", "AWS", "Google Cloud", "Azure",
        "Docker", "Kubernetes", "Git", "GitHub", "Linux", "Bash", "MATLAB", "Simulink", "LabVIEW", "SolidWorks",
        "AutoCAD", "Fusion 360", "CATIA", "Revit", "Arduino", "Raspberry Pi", "Verilog", "VHDL", "ROS",
        "Figma", "Sketch", "Adobe XD", "Photoshop", "Illustrator", "InDesign", "Premiere Pro", "After Effects",
        "Lightroom", "Final Cut Pro", "Canva", "Blender", "Unity", "Unreal Engine",
        "Excel", "PowerPoint", "Google Sheets", "Tableau", "Power BI", "Looker", "Stata", "SPSS", "SAS",
        "Pandas", "NumPy", "TensorFlow", "PyTorch", "scikit-learn", "Jupyter", "Machine learning",
        "Deep learning", "Data analysis", "Data visualization", "Statistics", "A/B testing",
        "Salesforce", "HubSpot", "Google Analytics", "SEO", "Mailchimp", "Shopify", "QuickBooks", "Bloomberg",
        "Financial modeling", "Jira", "Notion", "Asana", "Agile", "Scrum",
        "Public speaking", "Project management", "User research", "Customer service", "Event planning",
        "Grant writing", "Copywriting", "Social media", "CPR", "First Aid",
        "Spanish", "French", "Mandarin", "Cantonese", "Korean", "Japanese", "Hindi", "Arabic", "Portuguese",
        "German", "Italian", "Vietnamese", "Tagalog", "Russian", "American Sign Language",
    ]
    static let sectionOnlySkills = ["C", "R", "Go", "Word", "Outlook", "Office", "Keynote", "Pages"]

    static func parseSkills(section: [String], inline: [String], fullText: String) -> [String] {
        var out: [String] = []
        func add(_ s: String) {
            let t = s.trimmingCharacters(in: .whitespaces)
            guard t.count >= 1, t.count <= 40, !out.contains(where: { $0.caseInsensitiveCompare(t) == .orderedSame }) else { return }
            out.append(t)
        }
        for line in section {
            var text = line.trimmingCharacters(in: CharacterSet(charactersIn: "•●▪◦‣∙·*-–— "))
            // "Languages: Python, Java" → keep what's after the label.
            if let colon = text.firstIndex(of: ":"), text[..<colon].split(separator: " ").count <= 4 {
                text = String(text[text.index(after: colon)...])
            }
            splitList(text).forEach(add)
        }
        inline.forEach(add)
        let sectionText = section.joined(separator: " ")
        func covered(_ skill: String) -> Bool {
            out.contains { $0.components(separatedBy: "/").contains { $0.caseInsensitiveCompare(skill) == .orderedSame } }
        }
        for skill in knownSkills where contains(skill, in: fullText) && !covered(skill) { add(skill) }
        for skill in sectionOnlySkills where contains(skill, in: sectionText) { add(skill) }
        return Array(out.prefix(15))
    }

    /// Splits "Python, SQL; Excel | Figma • Git and Tableau" into its items, dropping sentences.
    static func splitList(_ text: String) -> [String] {
        var parts = [text]
        for sep in [",", ";", "|", "•", "·", "●", "▪", " and ", "\t"] {
            parts = parts.flatMap { $0.components(separatedBy: sep) }
        }
        return parts.compactMap { part in
            var p = part
            if let r = p.range(of: "(") { p = String(p[..<r.lowerBound]) } // "Spanish (fluent)"
            p = p.trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: ".:-–—*")))
            let words = p.split(separator: " ").count
            guard !p.isEmpty, p.count <= 40, words <= 4, p.rangeOfCharacter(from: .letters) != nil,
                  !p.lowercased().hasPrefix("proficient"), !p.lowercased().hasPrefix("familiar"),
                  !p.lowercased().hasPrefix("experience") else { return nil }
            return p
        }
    }

    /// Whole-word, case-insensitive (keeps "C++", "Node.js").
    static func contains(_ term: String, in text: String) -> Bool {
        let escaped = NSRegularExpression.escapedPattern(for: term)
        return firstMatch("(?i)(?<![A-Za-z0-9+#])" + escaped + "(?![A-Za-z0-9+#])", in: text) != nil
    }

    // MARK: - Places

    static let states = ["AL", "AK", "AZ", "AR", "CA", "CO", "CT", "DE", "FL", "GA", "HI", "ID", "IL", "IN", "IA",
        "KS", "KY", "LA", "ME", "MD", "MA", "MI", "MN", "MS", "MO", "MT", "NE", "NV", "NH", "NJ", "NM", "NY", "NC",
        "ND", "OH", "OK", "OR", "PA", "RI", "SC", "SD", "TN", "TX", "UT", "VT", "VA", "WA", "WV", "WI", "WY", "DC"]
    static let stateNames = ["Alabama": "AL", "Alaska": "AK", "Arizona": "AZ", "Arkansas": "AR", "California": "CA",
        "Colorado": "CO", "Connecticut": "CT", "Delaware": "DE", "Florida": "FL", "Georgia": "GA", "Hawaii": "HI",
        "Idaho": "ID", "Illinois": "IL", "Indiana": "IN", "Iowa": "IA", "Kansas": "KS", "Kentucky": "KY",
        "Louisiana": "LA", "Maine": "ME", "Maryland": "MD", "Massachusetts": "MA", "Michigan": "MI",
        "Minnesota": "MN", "Mississippi": "MS", "Missouri": "MO", "Montana": "MT", "Nebraska": "NE", "Nevada": "NV",
        "New Hampshire": "NH", "New Jersey": "NJ", "New Mexico": "NM", "New York": "NY", "North Carolina": "NC",
        "North Dakota": "ND", "Ohio": "OH", "Oklahoma": "OK", "Oregon": "OR", "Pennsylvania": "PA",
        "Rhode Island": "RI", "South Carolina": "SC", "South Dakota": "SD", "Tennessee": "TN", "Texas": "TX",
        "Utah": "UT", "Vermont": "VT", "Virginia": "VA", "Washington": "WA", "West Virginia": "WV",
        "Wisconsin": "WI", "Wyoming": "WY"]

    static func parseLocations(_ lines: [String]) -> [String] {
        var out: [String] = []
        let abbreviations = states.joined(separator: "|")
        let names = stateNames.keys.sorted { $0.count > $1.count }.joined(separator: "|")
        let pattern = #"\b([A-Z][a-zA-Z]+(?:[ .'-][A-Z][a-zA-Z]+){0,2}),\s?("# + abbreviations + "|" + names
            + #")\b(?!\s+[A-Z][a-z])"#
        for line in lines where !isSchoolLine(line) { // a school's own city isn't where they want to work
            for m in allMatches(pattern, in: line) {
                let city = m[1], state = stateNames[m[2]] ?? m[2]
                let place = "\(city), \(state)"
                // Not a list of skills like "Python, C" or a school name.
                guard !knownSkills.contains(city), !city.lowercased().contains("university"), !hasTitleWord(city),
                      !out.contains(place) else { continue }
                out.append(place)
            }
            if out.count >= 3 { break }
        }
        if lines.contains(where: { $0.lowercased().contains("remote") }) && !out.contains("Remote") { out.append("Remote") }
        return Array(out.prefix(3))
    }

    // MARK: - Interest areas

    /// Majors that point to areas (lowercased words in the field of study).
    static let majorAreas: [(String, [String])] = [
        ("computer science", ["software", "data"]), ("computer engineering", ["electrical", "software"]),
        ("software", ["software"]), ("data science", ["data", "analytics"]), ("statistics", ["data", "analytics"]),
        ("mathematics", ["data", "finance"]), ("math", ["data", "finance"]), ("symbolic systems", ["product", "data"]),
        ("electrical", ["electrical"]), ("mechanical", ["mechanical"]), ("aerospace", ["aerospace"]),
        ("aeronautics", ["aerospace"]), ("civil", ["civil"]), ("environmental", ["sustainability", "civil"]),
        ("chemical", ["chemical"]), ("materials", ["materials"]), ("bioengineering", ["biomedical"]),
        ("biomedical", ["biomedical"]), ("biology", ["biomedical", "research"]), ("chemistry", ["chemical", "research"]),
        ("physics", ["research", "aerospace"]), ("economics", ["finance", "consulting"]),
        ("finance", ["finance"]), ("accounting", ["accounting"]), ("business", ["consulting", "marketing"]),
        ("marketing", ["marketing"]), ("management science", ["consulting", "operations"]),
        ("psychology", ["mentalhealth", "research"]), ("cognitive science", ["uxdesign", "product"]),
        ("neuroscience", ["research", "medicine"]), ("nursing", ["nursing"]), ("public health", ["publichealth"]),
        ("human biology", ["medicine", "publichealth"]), ("political science", ["policy", "government"]),
        ("international relations", ["international", "policy"]), ("public policy", ["policy"]),
        ("history", ["writing", "law"]), ("english", ["writing", "journalism"]), ("journalism", ["journalism"]),
        ("communication", ["pr", "marketing"]), ("film", ["film"]), ("music", ["music"]), ("art", ["graphic"]),
        ("design", ["uxdesign", "graphic"]), ("architecture", ["architecture"]), ("education", ["teaching", "edtech"]),
        ("sociology", ["socialjustice", "research"]), ("urban", ["urban"]), ("earth", ["sustainability", "energy"]),
        ("energy", ["energy"]), ("pre-med", ["medicine"]), ("premed", ["medicine"]), ("law", ["law"]),
    ]

    /// Skills that point to an interest area (lowercased skill → InterestCatalog ids).
    static let skillAreas: [String: [String]] = {
        var map: [String: [String]] = [:]
        func add(_ skills: [String], _ areas: [String]) { for s in skills { map[s.lowercased(), default: []] += areas } }
        add(["Python", "Java", "JavaScript", "TypeScript", "Swift", "SwiftUI", "Kotlin", "C++", "C#", "Rust", "Ruby", "PHP",
             "HTML", "CSS", "React", "React Native", "Angular", "Vue", "Node.js", "Express", "Django", "Flask", "Spring",
             "GraphQL", "AWS", "Google Cloud", "Azure", "Docker", "Kubernetes", "Git", "GitHub", "Linux", "Bash", "Go"], ["software"])
        add(["SQL", "MySQL", "PostgreSQL", "MongoDB", "Pandas", "NumPy", "TensorFlow", "PyTorch", "scikit-learn", "Jupyter",
             "Machine learning", "Deep learning", "R", "Statistics"], ["data"])
        add(["Tableau", "Power BI", "Looker", "Excel", "Google Sheets", "Data analysis", "Data visualization", "A/B testing",
             "Stata", "SPSS", "SAS"], ["analytics"])
        add(["Financial modeling", "Bloomberg", "QuickBooks"], ["finance"])
        add(["SolidWorks", "AutoCAD", "Fusion 360", "CATIA", "MATLAB", "Simulink"], ["mechanical"])
        add(["Verilog", "VHDL", "Arduino", "Raspberry Pi", "LabVIEW"], ["electrical"])
        add(["ROS"], ["robotics"])
        add(["Revit"], ["architecture"])
        add(["Figma", "Sketch", "Adobe XD", "User research"], ["uxdesign"])
        add(["Photoshop", "Illustrator", "InDesign", "Canva"], ["graphic"])
        add(["Premiere Pro", "After Effects", "Final Cut Pro", "Lightroom"], ["film"])
        add(["Blender", "Unity", "Unreal Engine"], ["gamedesign"])
        add(["Salesforce", "HubSpot"], ["sales"])
        add(["Google Analytics", "SEO", "Mailchimp", "Social media", "Copywriting"], ["marketing"])
        add(["Grant writing"], ["nonprofit"])
        add(["CPR", "First Aid"], ["medicine"])
        return map
    }()

    /// Phrases that mean something else than their words ("equity research" is finance, not
    /// social justice), rewritten before counting.
    static let phraseFixes = [("equity research", "investment research"), ("private equity", "investment"),
                              ("home equity", "banking"), ("data entry", "office"), ("food service", "restaurant")]

    static func parseAreas(titles: [String], field: String, skills: [String], text: String) -> [String] {
        func fix(_ t: String) -> String { phraseFixes.reduce(t) { $0.replacingOccurrences(of: $1.0, with: $1.1) } }
        let titleText = fix(titles.joined(separator: " ").lowercased())
        let skillText = skills.joined(separator: " ").lowercased()
        // "Full-stack" counts as the phrase "full stack".
        let allText = fix(text.lowercased().replacingOccurrences(of: "-", with: " "))
        let titleWords = wordList(titleText), skillWords = wordList(skillText), allWords = wordList(allText)
        var score: [String: Double] = [:]
        var distinct: [String: Set<String>] = [:]
        var inATitle: Set<String> = []
        for (area, keywords) in AreaKeywords.byArea {
            for keyword in keywords {
                let phrase = keyword.contains(" ") || keyword.contains("&")
                func count(_ words: [String], _ text: String) -> Int {
                    phrase ? text.components(separatedBy: keyword).count - 1 : words.filter { $0 == keyword }.count
                }
                let inTitles = count(titleWords, titleText), inSkills = count(skillWords, skillText)
                let inAll = min(count(allWords, allText), 4) // one word repeated a lot shouldn't decide it
                guard inTitles + inSkills + inAll > 0 else { continue }
                score[area, default: 0] += Double(inTitles) * 3 + Double(inSkills) + Double(inAll)
                if inTitles > 0 { inATitle.insert(area) }
                distinct[area, default: []].insert(keyword)
            }
        }
        // Skills point to areas too (JavaScript → Software, SolidWorks → Mechanical).
        for skill in skills {
            for area in skillAreas[skill.lowercased()] ?? [] {
                score[area, default: 0] += 2
                distinct[area, default: []].insert("skill:" + skill.lowercased())
            }
        }
        let lowerField = field.lowercased()
        for (major, areas) in majorAreas where !lowerField.isEmpty && lowerField.contains(major) {
            for (i, area) in areas.enumerated() {
                score[area, default: 0] += i == 0 ? 8 : 5
                distinct[area, default: []].insert("major")
            }
        }
        // Enough evidence: several different keywords, or the major, or a job title.
        let strong = score.filter { area, s in
            let d = distinct[area] ?? []
            return s >= 4 && (d.count >= 2 || d.contains("major") || inATitle.contains(area))
        }
        return strong.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.prefix(6).map(\.key)
    }

    // MARK: - Helpers

    /// Lowercase words, keeping "co-op" whole and also as "co" and "op" (like the jobs server).
    static func wordList(_ text: String) -> [String] {
        var out: [String] = []
        let separators = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-")).inverted
        for word in text.lowercased().components(separatedBy: separators) where !word.isEmpty {
            out.append(word)
            if word.contains("-") { out += word.split(separator: "-").map(String.init) }
        }
        return out
    }

    static func stripDates(_ text: String) -> String {
        var t = text
        let patterns = [
            #"(?i)\b(?:jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\.?\s+(?:19|20)\d\d"#,
            #"(?i)\b(?:spring|summer|fall|autumn|winter)\s+(?:19|20)\d\d"#,
            #"\b(?:19|20)\d\d\b"#, #"(?i)\bpresent\b"#, #"(?i)\bcurrent\b"#, #"\s*[-–—]\s*$"#,
            #"\(\s*\d+\s*(?:months?|years?|yrs?|mos?)[^)]*\)"#,
        ]
        for p in patterns { t = t.replacingOccurrences(of: p, with: "", options: .regularExpression) }
        return t.replacingOccurrences(of: #"\s{2,}"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "-–—,|·")))
    }

    static func firstMatch(_ pattern: String, in text: String) -> [String]? {
        allMatches(pattern, in: text).first
    }

    /// Every match, as [whole match, group 1, group 2, …] ("" for a group that didn't take part).
    static func allMatches(_ pattern: String, in text: String) -> [[String]] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = text as NSString
        return regex.matches(in: text, range: NSRange(location: 0, length: ns.length)).map { m in
            (0..<m.numberOfRanges).map { i in
                let r = m.range(at: i)
                return r.location == NSNotFound ? "" : ns.substring(with: r)
            }
        }
    }
}
