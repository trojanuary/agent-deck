import XCTest
@testable import AgentSignal

/// Small helpers that decide what text you see.
final class FormattingTests: AgentSignalTestCase {

    func test_F01_pathsAreShortenedForDisplay() {
        XCTAssertEqual(tildePath(TestEnv.home + "/code/app"), "~/code/app")
        XCTAssertEqual(tildePath("/private/tmp/test"), "/tmp/test")
        XCTAssertEqual(tildePath("/scratch/run"), "/scratch/run")
    }

    func test_F02_agesAreShort() {
        XCTAssertEqual(shortAge(Date()), "now")
        XCTAssertEqual(shortAge(Date().addingTimeInterval(-4 * 60)), "4m")
        XCTAssertEqual(shortAge(Date().addingTimeInterval(-2 * 3600)), "2h")
        XCTAssertEqual(shortAge(Date().addingTimeInterval(-3 * 86400)), "3d")
    }

    func test_F03_machineNameDropsMacOSNumberSuffix() {
        XCTAssertEqual(Store.cleanMachineName("MacBook Pro (38)"), "MacBook Pro")
        XCTAssertEqual(Store.cleanMachineName("Mac Studio"), "Mac Studio")
    }

    func test_F04_toolInputSummaryShowsTheCommand() {
        let input = JSONValue.object(["command": .string("npm install"), "description": .string("install deps")])
        XCTAssertEqual(input.summary, "npm install")
        XCTAssertEqual(JSONValue.object(["file_path": .string("/a/b.swift")]).summary, "/a/b.swift")
    }

    func test_F05_businessLabelIsDetected() {
        XCTAssertTrue(Account(agent: .codex, label: "Business", configDir: "").isBusiness)
        XCTAssertTrue(Account(agent: .codex, label: "Work", configDir: "").isBusiness)
        XCTAssertFalse(Account(agent: .codex, label: "Personal", configDir: "").isBusiness)
    }

    func test_F06_machineIconMatchesKind() {
        XCTAssertEqual(machineSymbol("hpc-login01 (SSH)"), "server.rack")
        XCTAssertEqual(machineSymbol("Mac Studio"), "desktopcomputer")
        XCTAssertEqual(machineSymbol("MacBook Pro"), "laptopcomputer")
    }

    func test_F07_timeLeftReadsShort() {
        let now = Date()
        XCTAssertEqual(timeLeft(until: now.addingTimeInterval(45 * 60), now: now), "45m")
        XCTAssertEqual(timeLeft(until: now.addingTimeInterval(68 * 60), now: now), "1h 8m")
        XCTAssertEqual(timeLeft(until: now.addingTimeInterval(2 * 3600), now: now), "2h")
        XCTAssertEqual(timeLeft(until: now.addingTimeInterval(51 * 3600), now: now), "2d 3h")
        XCTAssertEqual(timeLeft(until: now.addingTimeInterval(10), now: now), "1m")
    }
}
