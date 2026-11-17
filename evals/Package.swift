// swift-tools-version: 6.2
// Runs the app's Apple Intelligence prompts on this Mac's on-device model and scores the answers.
// See README.md. Needs macOS 26 or newer with Apple Intelligence turned on.
import PackageDescription

let package = Package(
    name: "CareerPilotEvals",
    platforms: [.macOS(.v26)],
    targets: [
        .executableTarget(
            name: "CareerPilotEvals",
            path: "Sources/CareerPilotEvals",
            swiftSettings: [.swiftLanguageMode(.v5), .define("CAREERPILOT_EVALS")]
        ),
    ]
)
