import Foundation

// Tests for NameScrub: the student's name never reaches the cloud AI (#260).
func runNameTests() {
    print("17. Taking the student's name out of cloud AI requests")
    let names = ["Maya Patel", "Maya"]
    check(NameScrub.scrub("Hi, I'm Maya Patel and I led the launch.", names: names) == "Hi, I'm the student and I led the launch.",
          "full name becomes one \"the student\"", NameScrub.scrub("Hi, I'm Maya Patel and I led the launch.", names: names))
    check(NameScrub.scrub("Maya: built the app. Patel family business.", names: names) == "the student: built the app. the student family business.",
          "first and last name alone are taken out too", NameScrub.scrub("Maya: built the app. Patel family business.", names: names))
    check(NameScrub.scrub("Mayan history, Mayapur trip", names: names) == "Mayan history, Mayapur trip",
          "only whole words: Mayan stays", NameScrub.scrub("Mayan history, Mayapur trip", names: names))

    let will = ["Will Chen", "Will"]
    check(NameScrub.scrub("I will ship it. Will Chen wrote this.", names: will) == "I will ship it. the student wrote this.",
          "a name that's also a word only matches with its capital", NameScrub.scrub("I will ship it. Will Chen wrote this.", names: will))
    check(NameScrub.scrub("Hello", names: ["", "A"]) == "Hello", "empty and one-letter names change nothing", NameScrub.scrub("Hello", names: ["", "A"]))

    let body = try! JSONSerialization.data(withJSONObject: [
        "context": "Name: Maya Patel.\nAbout them: Maya builds apps.",
        "messages": [["role": "user", "content": "Write it as Maya would"]],
        "count": 3,
        "Maya": "a field named like her stays",
    ])
    let out = try! JSONSerialization.jsonObject(with: NameScrub.scrubJSON(body, names: names)) as! [String: Any]
    let text = String(data: NameScrub.scrubJSON(body, names: names), encoding: .utf8) ?? ""
    check(!text.contains("Maya builds") && !text.contains("as Maya") && !text.contains("Patel"), "no name left in any text in the request", text)
    check(out["count"] as? Int == 3 && out["Maya"] != nil, "numbers and field names aren't changed", out)
    check(NameScrub.scrubJSON(body, names: []) == body, "no name known: the request is sent as is", "")
}
