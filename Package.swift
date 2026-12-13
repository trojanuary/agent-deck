// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AgentDeck",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "AgentDeck", path: "Sources/AgentDeck"),
        // Run with `swift test`. No test touches your real agent settings or data:
        // each one works in a temporary folder (see TestSupport.swift).
        .testTarget(name: "AgentDeckTests", dependencies: ["AgentDeck"], path: "Tests/AgentDeckTests"),
    ]
)
