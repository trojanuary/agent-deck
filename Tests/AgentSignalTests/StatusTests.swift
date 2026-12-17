import XCTest
@testable import AgentSignal

/// Which hook event puts a session in which status (Store.status(for:)).
final class StatusTests: AgentSignalTestCase {

    private func status(_ agent: AgentKind, _ name: String, _ payload: [String: JSONValue] = [:]) -> SessionStatus? {
        Store.status(for: HookEvent(agent: agent, event: name, time: Date(), payload: payload, configDir: ""))
    }

    func test_S01_claudeEventsMapToStatuses() {
        XCTAssertEqual(status(.claude, "SessionStart"), .starting)
        XCTAssertEqual(status(.claude, "UserPromptSubmit"), .working)
        XCTAssertEqual(status(.claude, "PreToolUse"), .working)
        XCTAssertEqual(status(.claude, "PostToolUse"), .working)
        XCTAssertEqual(status(.claude, "PermissionRequest"), .needsYou)
        XCTAssertEqual(status(.claude, "Stop"), .finished)
        XCTAssertEqual(status(.claude, "SessionEnd"), .stopped)
    }

    func test_S02_claudeIdleReminderIsNotAQuestion() {
        XCTAssertNil(status(.claude, "Notification", ["notification_type": .string("idle_prompt")]))
        XCTAssertEqual(status(.claude, "Notification", ["notification_type": .string("permission_prompt")]), .needsYou)
        XCTAssertEqual(status(.claude, "Notification"), .needsYou)
    }

    func test_S07_onlyRealQuestionsAndErrorsAreNeedsYou() {
        for type in ["elicitation_dialog", "agent_needs_input", "quota_auto_resume_stale"] {
            XCTAssertEqual(status(.claude, "Notification", ["notification_type": .string(type)]), .needsYou, type)
        }
        for type in ["auth_success", "elicitation_complete", "elicitation_response", "agent_completed", "plugin_notification", "something_new"] {
            XCTAssertNil(status(.claude, "Notification", ["notification_type": .string(type)]), type)
        }
        XCTAssertEqual(status(.claude, "Notification", ["notification_type": .string("quota_auto_resume_fired")]), .working)
        // A turn that ends on an API error (rate limit, sign-in) sends StopFailure, not Stop.
        XCTAssertEqual(status(.claude, "StopFailure", ["error": .string("rate_limit")]), .needsYou)
    }

    func test_S03_codexEventsMapToStatuses() {
        XCTAssertEqual(status(.codex, "SessionStart"), .starting)
        XCTAssertEqual(status(.codex, "UserPromptSubmit"), .working)
        XCTAssertEqual(status(.codex, "PermissionRequest"), .needsYou)
        XCTAssertEqual(status(.codex, "Stop"), .finished)
        XCTAssertEqual(status(.codex, "Interrupt"), .finished)
        XCTAssertEqual(status(.codex, "SessionEnd"), .stopped)
    }

    func test_S04_antigravityEventsMapToStatuses() {
        XCTAssertEqual(status(.agy, "SessionStart"), .starting)
        XCTAssertEqual(status(.agy, "PreInvocation"), .working)
        XCTAssertEqual(status(.agy, "PreToolUse"), .working)
        XCTAssertEqual(status(.agy, "PostInvocation"), .finished)
        XCTAssertEqual(status(.agy, "Stop"), .finished)
    }

    func test_S05_unknownEventsKeepTheCurrentStatus() {
        XCTAssertNil(status(.claude, "SomethingNew"))
        XCTAssertNil(status(.codex, "PreCompactX"))
    }

    func test_S06_whereTheAgentRunsIsDetected() {
        XCTAssertEqual(RunsIn.from(bundleID: "com.apple.Terminal", termProgram: nil), .terminal)
        XCTAssertEqual(RunsIn.from(bundleID: nil, termProgram: "ghostty"), .ghostty)
        XCTAssertEqual(RunsIn.from(bundleID: "com.anthropic.claudefordesktop", termProgram: nil), .claudeApp)
        XCTAssertEqual(RunsIn.from(bundleID: "com.openai.codex", termProgram: nil), .codexApp)
        XCTAssertEqual(RunsIn.from(bundleID: "com.google.antigravity", termProgram: nil), .antigravityApp)
        XCTAssertEqual(RunsIn.from(bundleID: "com.microsoft.VSCode", termProgram: "vscode"), .vscode)
        XCTAssertEqual(RunsIn.from(bundleID: nil, termProgram: nil), .other)
    }

    @MainActor func test_S08_menuBarCountsAlertsAndWaitingSessionsButNotSnoozedOnes() {
        UserDefaults.standard.removeObject(forKey: "snoozed")
        defer { UserDefaults.standard.removeObject(forKey: "snoozed") }
        let store = Store(live: false)
        let now = Date()
        store.data.accounts = [Account(agent: .claude, configDir: "/c", usage: [
            UsageWindow(name: "Weekly", usedPercent: 92, resetsAt: now.addingTimeInterval(86400))])]
        var waiting = Session(id: "w1", agent: .claude, machine: "Mac", folder: "/w", title: "Add retries", runsIn: .ghostty)
        waiting.status = .needsYou
        store.data.sessions = [waiting]
        let alerts = store.attention.count
        XCTAssertGreaterThanOrEqual(alerts, 1, "the 92% limit is an alert")
        XCTAssertEqual(store.menuBarCount(now: now), alerts + 1, "alerts plus the waiting session")

        store.snooze(Store.snoozeKey(waiting), until: now.addingTimeInterval(3600))
        XCTAssertEqual(store.menuBarCount(now: now), alerts, "a snoozed session isn't counted")
        let limit = store.attention.first { $0.id.hasPrefix("usage ") }!
        store.snooze(Store.snoozeKey(limit), until: now.addingTimeInterval(3600))
        XCTAssertEqual(store.menuBarCount(now: now), alerts - 1, "nor is a snoozed alert")
        XCTAssertEqual(store.menuBarCount(now: now.addingTimeInterval(7200)), alerts + 1, "both count again once the snooze runs out")

        // A new request from the same session isn't snoozed.
        store.data.sessions[0].statusSince = now.addingTimeInterval(60)
        XCTAssertNil(store.snoozedUntil(Store.snoozeKey(store.data.sessions[0]), now: now))
        store.unsnooze(Store.snoozeKey(limit))
        XCTAssertNil(store.snoozedUntil(Store.snoozeKey(limit), now: now))
        store.expireSnoozes(now: now.addingTimeInterval(7200))
        XCTAssertTrue(store.snoozes.isEmpty, "run-out snoozes are dropped")
    }
}
