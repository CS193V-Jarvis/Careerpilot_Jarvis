import Foundation

// Tests for the app's plain-Swift logic: the resume reader (ResumeParser.swift), the review list
// (ResumeFindings.swift) and password checks (PasswordStrength.swift). Run from the project folder:
//   npm run app:check
// Every sample is made up.

var failures = 0
func check(_ ok: Bool, _ what: String, _ got: Any) {
    if ok { print("  ✓ \(what)") } else { failures += 1; print("  ✗ \(what) — got: \(got)") }
}
func has(_ list: [String], _ item: String) -> Bool { list.contains { $0.caseInsensitiveCompare(item) == .orderedSame } }
let now = ISO8601DateFormatter().date(from: "2026-11-19T12:00:00Z")!

let samples: [(name: String, text: String, test: (ParsedResume) -> Void)] = [
("1. College student, classic layout", """
JORDAN LEE
Palo Alto, CA | jordan.lee@stanford.edu | (650) 555-0101 | linkedin.com/in/jordanlee
EDUCATION
Stanford University, Stanford, CA                                  Expected June 2027
B.S. in Computer Science, Minor in Economics — GPA 3.8
Relevant Coursework: Data Structures, Machine Learning
EXPERIENCE
Software Engineering Intern | Acme Health | San Francisco, CA          Jun 2025 – Sep 2025
• Built a patient check-in feature in Swift used by 12 clinics, cutting wait times by 20%
• Wrote SQL dashboards in Tableau for the operations team
Teaching Assistant, Stanford Computer Science Department               Jan 2025 – Present
• Led weekly sections for 30 students in Python
PROJECTS
StudyBuddy — iOS app with SwiftUI and Firebase
• Shipped to 400 students in the first month
SKILLS
Languages: Python, Swift, Java, SQL, C++
Tools: Git, Figma, Excel, Tableau
""", { r in
    check(r.education.level == .undergrad, "level undergraduate", r.education.level as Any)
    check(r.education.field == "Computer Science", "field Computer Science", r.education.field)
    check(r.education.school == "Stanford University", "school Stanford University", r.education.school)
    check(r.education.graduation == "June 2027", "graduation June 2027", r.education.graduation)
    check(has(r.titles, "Software Engineering Intern"), "title Software Engineering Intern", r.titles)
    check(has(r.titles, "Teaching Assistant"), "title Teaching Assistant", r.titles)
    check(has(r.skills, "Python") && has(r.skills, "Swift") && has(r.skills, "C++") && has(r.skills, "Figma"), "skills incl. Python, Swift, C++, Figma", r.skills)
    check(!r.skills.contains { $0.contains("@") || $0.contains("555") }, "no email or phone in skills", r.skills)
    check(has(r.locations, "Palo Alto, CA"), "location Palo Alto, CA", r.locations)
    check(!has(r.locations, "Stanford, CA"), "not the school's own city", r.locations)
    check(r.areaIDs.first == "software", "top area software", r.areaIDs)
    check(r.bullets.contains { $0.text.contains("12 clinics") && $0.title == "Software Engineering Intern" }, "keeps the impact bullet, under its job", r.bullets)
    check(r.bullets.contains { $0.text.contains("30 students") && $0.title == "Teaching Assistant" }, "second job's bullet is under that job", r.bullets)
    check(!r.bullets.contains { $0.text.contains("|") }, "a job's header line isn't a bullet", r.bullets.map(\.text))
}),
("2. LinkedIn 'Save to PDF'", """
Contact
www.linkedin.com/in/maria-gomez
Top Skills
Financial Modeling
Excel
Public Speaking
Languages
Spanish (Native or Bilingual)
Maria Gomez
Economics student at UCLA | Aspiring investment banking analyst
Los Angeles, California, United States
Summary
I love markets and helping small businesses grow.
Experience
Goldman Sachs
Summer Analyst
June 2025 - August 2025 (3 months)
New York, New York, United States
Built comparable company analyses for three deals.
Bruin Investment Fund
Equity Research Analyst
September 2024 - Present (1 year 3 months)
Education
University of California, Los Angeles
Bachelor of Arts - BA, Economics · (2023 - 2027)
""", { r in
    check(r.foundSections, "found LinkedIn's sections", r.foundSections)
    check(r.education.level == .undergrad, "level undergraduate", r.education.level as Any)
    check(r.education.field == "Economics", "field Economics", r.education.field)
    check(r.education.school.hasPrefix("University of California"), "school University of California…", r.education.school)
    check(r.education.graduation == "2027", "graduation 2027", r.education.graduation)
    check(has(r.titles, "Summer Analyst") && has(r.titles, "Equity Research Analyst"), "titles Summer Analyst, Equity Research Analyst", r.titles)
    check(r.organizations.first == "Goldman Sachs", "organization Goldman Sachs (line above)", r.organizations)
    check(has(r.skills, "Financial Modeling") && has(r.skills, "Excel") && has(r.skills, "Spanish"), "skills incl. Financial Modeling, Excel, Spanish", r.skills)
    check(!has(r.skills, "Maria Gomez") && !r.skills.contains { $0.contains("UCLA") || $0.contains("United States") || $0 == "California" }, "no name, headline or city in skills", r.skills)
    check(has(r.locations, "Los Angeles, CA"), "location Los Angeles, CA (from the state name)", r.locations)
    check(r.areaIDs.contains("finance"), "area finance", r.areaIDs)
    check(!r.areaIDs.contains("socialjustice"), "\"Equity Research\" isn't social justice", r.areaIDs)
}),
("3. Career changer, finished school years ago", """
Sam Patel
Austin, TX · Open to remote
PROFILE
Former middle school teacher moving into UX design.
EXPERIENCE
UX Design Fellow — Austin Design Collective (2025 – Present)
- Ran 15 user interviews and redesigned the volunteer sign-up flow; sign-ups rose 35%
Science Teacher, Lakeview Middle School, 2016 – 2024
- Designed a project-based curriculum for 120 students a year
EDUCATION
University of Texas at Austin — B.A., Biology, 2015
CERTIFICATIONS
Google UX Design Certificate
SKILLS
Figma • User research • Prototyping • Usability testing • Public speaking
""", { r in
    check(r.education.level == .notInSchool, "level Not in school (graduated 2015)", r.education.level as Any)
    check(r.education.field.isEmpty, "no major kept for someone not in school", r.education.field)
    check(r.education.school.hasPrefix("University of Texas"), "school University of Texas…", r.education.school)
    check(has(r.titles, "UX Design Fellow") && has(r.titles, "Science Teacher"), "titles UX Design Fellow, Science Teacher", r.titles)
    check(r.organizations.first == "Austin Design Collective", "organization Austin Design Collective (dates in brackets)", r.organizations)
    check(has(r.skills, "Figma") && has(r.skills, "User research"), "skills incl. Figma, User research", r.skills)
    check(has(r.locations, "Austin, TX") && has(r.locations, "Remote"), "locations Austin, TX and Remote", r.locations)
    check(r.areaIDs.contains("uxdesign"), "area uxdesign", r.areaIDs)
    check(r.areaIDs.contains("teaching"), "area teaching", r.areaIDs)
}),
("4. High school student", """
Alex Kim
Seattle, WA
Education
Roosevelt High School — Class of 2028
Experience
Barista, Bean There Cafe (Summer 2025)
• Trained 3 new baristas and handled the morning rush
Volunteer Tutor, Seattle Public Library
• Tutor 6 middle schoolers in math every week
Skills
Customer service, Spanish, Canva
""", { r in
    check(r.education.level == .highSchool, "level High school", r.education.level as Any)
    check(r.education.graduation == "2028", "graduation 2028", r.education.graduation)
    check(r.education.school == "Roosevelt High School", "school Roosevelt High School", r.education.school)
    check(has(r.titles, "Barista"), "title Barista", r.titles)
    check(has(r.skills, "Customer service") && has(r.skills, "Canva"), "skills incl. Customer service, Canva", r.skills)
    check(has(r.locations, "Seattle, WA"), "location Seattle, WA", r.locations)
    check(r.areaIDs.contains("teaching"), "area teaching (from the Tutor title)", r.areaIDs)
}),
("5. Bootcamp graduate", """
TAYLOR BROOKS | Denver, CO
SUMMARY
Full-stack developer who finished a coding bootcamp after five years in retail.
TECHNICAL SKILLS
JavaScript, React, Node.js, PostgreSQL, HTML/CSS, Git
EDUCATION
Turing School of Software & Design — Full Stack Bootcamp, 2026
WORK HISTORY
Store Manager — Target, Denver, CO — 2019 to 2025
• Managed a team of 14 and grew holiday sales 12%
""", { r in
    check(r.education.level == .bootcamp, "level Bootcamp", r.education.level as Any)
    check(r.education.school.hasPrefix("Turing School"), "school Turing School…", r.education.school)
    check(has(r.skills, "JavaScript") && has(r.skills, "React") && has(r.skills, "Node.js"), "skills incl. JavaScript, React, Node.js", r.skills)
    check(has(r.titles, "Store Manager"), "title Store Manager", r.titles)
    check(!has(r.skills, "HTML") && !has(r.skills, "CSS"), "HTML/CSS not repeated as HTML and CSS", r.skills)
    check(r.areaIDs.contains("software"), "area software", r.areaIDs)
}),
("6. Community college, nursing", """
Priya Shah
Fremont, CA
EDUCATION
Ohlone Community College — Associate of Science, Nursing (expected May 2027)
EXPERIENCE
Patient Care Volunteer, Washington Hospital, 2025 – Present
- Support nurses with patient intake on weekends
SKILLS
CPR, First Aid, Customer service
""", { r in
    check(r.education.level == .communityCollege, "level Community college", r.education.level as Any)
    check(r.education.field == "Nursing", "field Nursing", r.education.field)
    check(r.education.graduation == "May 2027", "graduation May 2027", r.education.graduation)
    check(has(r.skills, "CPR"), "skill CPR", r.skills)
    check(r.locations == ["Fremont, CA"], "\"Washington Hospital\" isn't the state of Washington", r.locations)
    check(r.areaIDs.contains("nursing") || r.areaIDs.contains("medicine"), "area nursing or medicine", r.areaIDs)
}),
("7. Pasted text, no headings", """
I'm a junior studying Mechanical Engineering at Georgia Tech. Last summer I was a manufacturing engineering intern at Boeing in Seattle, WA, where I used SolidWorks and MATLAB to redesign a fixture.
""", { r in
    check(!r.foundSections, "no sections (searched everything)", r.foundSections)
    check(r.education.field == "Mechanical Engineering" && r.education.level == .undergrad, "a junior studying Mechanical Engineering", r.education.summary)
    check(has(r.skills, "SolidWorks") && has(r.skills, "MATLAB"), "skills SolidWorks, MATLAB", r.skills)
    check(r.areaIDs.contains("mechanical"), "area mechanical", r.areaIDs)
    check(has(r.locations, "Seattle, WA"), "location Seattle, WA", r.locations)
}),
("8. Nothing useful", "hello", { r in
    check(r.education.isEmpty && r.skills.isEmpty && r.titles.isEmpty, "finds nothing, without crashing", r)
}),
// Issue #194: a job's header line was read as one of its bullets when it had no known title word,
// or was long enough to look like a sentence. Each header here sits right above its bullets.
("9. Headers without a known title, or long ones (#194)", """
EXPERIENCE
StudyLoop, co-founder and product lead for a campus study app
• Grew weekly users from 40 to 600 in one term by running user interviews
• Wrote the product spec and led a team of four engineers
The Stanford Daily · Data Desk
Sep 2024 – Present
• Built an elections dashboard read by 20,000 people on election night
Palo Alto Food Bank, organizing weekend shifts for the youth program
• Scheduled 50 volunteers each weekend with a shared Google Sheet
PROJECTS
Campus Eats — a SwiftUI app for dining hall menus
• Shipped to 300 students in the first two weeks of the quarter
""", { r in
    let texts = r.bullets.map(\.text)
    check(!texts.contains { $0.contains("co-founder and product lead") }, "a long header isn't a bullet", texts)
    check(!texts.contains { $0.contains("organizing weekend shifts") }, "a header with no title word isn't a bullet", texts)
    check(!texts.contains { $0.contains("Data Desk") || $0.contains("Present") }, "nor its date line", texts)
    check(r.bullets.count == 5, "exactly the 5 real bullets", texts)
    check(r.bullets.first { $0.text.contains("600") }?.header == "StudyLoop, co-founder and product lead for a campus study app",
          "bullets keep the header they were under", r.bullets.map(\.header))
    check(r.bullets.first { $0.text.contains("elections dashboard") }?.header == "The Stanford Daily · Data Desk",
          "the next job's bullet is under the next header, not the one before", r.bullets.map(\.header))
    check(r.bullets.first { $0.text.contains("50 volunteers") }?.header == "Palo Alto Food Bank, organizing weekend shifts for the youth program",
          "a header with no title word still starts its own section", r.bullets.map(\.header))
    check(r.bullets.first { $0.text.contains("300 students") }?.header == "Campus Eats — a SwiftUI app for dining hall menus",
          "a project's bullets are under the project", r.bullets.map(\.header))
}),
// A common template: the organization and place on one line, the role and dates on the next, then
// bullets. Two jobs with the same title, a long "A + B" organization with two places, and bullets
// that wrap (one onto a capitalized line). Made up, in the layout of a real student's resume (#194).
("11. Two-line headers: organization and place, then role and dates (#194)", """
WORK EXPERIENCE
Northbay University — Center for Brain Imaging  Riverton, CA
Research Assistant  Jul 2026–present
●  Developing a data pipeline to turn raw scanner files into standardized,
analysis-ready research datasets
State University — Summer Research Program  Lakeview, MI
Research Assistant  May–Aug 2024
●  Developed a Python library for simulated group discussions between
survey-based personas
Math Department at Lakeshore Community College  Royal Oak, MI
College Algebra–Calculus II Supplemental Instructor  Dec 2022–May 2025
●  Led interactive math lectures for about 15 students per session in courses from College Algebra through
Calculus II
Leadership & Activities
Westside Ballet Academy + Maria’s School of Ballet  Lyon, France + Troy, MI
Ballet Artist + Founder  Jan 2012 - Present
●  Trained at the academy and qualified for the national finals of a youth ballet competition
●  Founded a free ballet studio serving 50+ children from underserved neighborhoods
""", { r in
    let texts = r.bullets.map(\.text)
    check(r.bullets.count == 5, "exactly the 5 real bullets", texts)
    check(!texts.contains { $0.contains("Ballet Academy +") || $0.contains("Summer Research Program") || $0.contains("Center for Brain Imaging") },
          "an organization line isn't a bullet", texts)
    check(texts.contains("Developing a data pipeline to turn raw scanner files into standardized, analysis-ready research datasets"),
          "a wrapped bullet is joined", texts)
    check(texts.contains { $0.hasSuffix("from College Algebra through Calculus II") }, "even when the wrapped part starts with a capital", texts)
    let headers = r.bullets.map(\.header)
    check(headers.first == "Research Assistant, Northbay University — Center for Brain Imaging", "the header is the role, then where", headers)
    check(headers[safe: 1] == "Research Assistant, State University — Summer Research Program", "a second job with the same title keeps its own header", headers)
    check(headers.last == "Ballet Artist + Founder, Westside Ballet Academy + Maria’s School of Ballet", "places (even “Lyon, France + Troy, MI”) and dates are left out", headers)
    let sections = ResumeFindings.lines(from: r.bullets, existing: []).map(\.section)
    check(Set(sections).count == 4, "four experiences, four sections (the two Research Assistant jobs stay apart)", sections)
}),
("12. The same, with the place and dates on lines of their own", """
EXPERIENCE
Westside Ballet Academy + Maria’s School of Ballet
Lyon, France + Troy, MI
Ballet Artist + Founder
Jan 2012 - Present
●  Founded a free ballet studio serving 50+ children from underserved neighborhoods
""", { r in
    check(r.bullets.map(\.header) == ["Ballet Artist + Founder, Westside Ballet Academy + Maria’s School of Ballet"],
          "the place and date lines are skipped", r.bullets.map(\.header))
}),
("13. Long wrapped bullets, and a Skills & Projects section after activities (#194)", """
EXPERIENCE
State University — Summer Research Program  Lakeview, MI
Research Assistant  May–Aug 2024
●  Developed a Python research library enabling ensemble-based agent interactions between
nationally representative personas
●  Revitalized an inactive club, leading 8 officers and coordinating about 30 events while growing its yearly budget
from $400 to $8,000 through faculty negotiations, strategic proposals, and a new alumni giving campaign
Leadership & Activities
Westside Ballet Academy  Lyon, France
Ballet Artist + Founder  Jan 2012 - Present
●  Founded a free ballet studio serving 50+ children from underserved neighborhoods
SKILLS & PROJECTS
●  Projects:
●  Compass: Won a hackathon building an AI-powered iOS app for students moving to a new city, integrating
Claude API for personalized action planning and location-based resource matching
●  Pedi-Synth: Co-wrote a paper on fine-tuning an image model on 7,000+ chest X-rays for synthetic images
""", { r in
    let lines = ResumeFindings.lines(from: r.bullets, existing: [])
    let texts = lines.map(\.text)
    check(!r.titles.contains { $0.lowercased().contains("representative personas") }, "the wrapped part of a bullet isn't a job title", r.titles)
    check(texts.contains { $0.hasSuffix("and a new alumni giving campaign") }, "a long line is kept whole (up to 240 characters)", texts)
    check(texts.contains("Compass: Won a hackathon building an AI-powered iOS app for students moving to a new city, integrating Claude API for personalized action planning and location-based resource matching"),
          "a long bullet wrapped onto a capitalized line, right above the next bullet, is joined", texts)
    check(!lines.contains { $0.section.hasPrefix("Claude API") }, "and that line isn't made a header", lines.map(\.section))
    check(lines.first { $0.text.hasPrefix("Compass") }?.section == "Projects",
          "a new section doesn't carry the last job's header: projects go under Projects", lines.map(\.section))
}),
("10. A bullet split over two lines (as PDFs often do)", """
EXPERIENCE
Teaching Assistant, Stanford Computer Science Department    Jan 2025 – Present
• Led weekly sections for 30 students in Python and graded
problem sets for the intro course
• Held office hours twice a week for students who were stuck
""", { r in
    let texts = r.bullets.map(\.text)
    check(texts.contains("Led weekly sections for 30 students in Python and graded problem sets for the intro course"),
          "the two halves are joined", texts)
    check(r.bullets.count == 2, "two bullets, not three", texts)
    check(r.bullets.allSatisfy { $0.title == "Teaching Assistant" }, "both under the job", r.bullets.map(\.title))
}),
]

for sample in samples {
    print(sample.name)
    sample.test(ResumeParser.parse(sample.text, now: now))
}
runFindingsTests()
runPasswordTests()
print(failures == 0 ? "\nAll passed." : "\n\(failures) failed.")
exit(failures == 0 ? 0 : 1)
