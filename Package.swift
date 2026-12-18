// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AgentSignal",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "AgentSignal", path: "Sources/AgentSignal"),
        // Run with `swift test`. No test touches your real agent settings or data:
        // each one works in a temporary folder (see TestSupport.swift).
        .testTarget(name: "AgentSignalTests", dependencies: ["AgentSignal"], path: "Tests/AgentSignalTests"),
    ]
)
