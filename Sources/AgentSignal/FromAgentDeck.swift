import AppKit

/// AgentSignal was called Agent Deck up to version 0.1. This file carries an Agent Deck install
/// over to the new name: its data folder, its settings and the hooks it added to each agent.
/// Everything about the old name lives here, so it can all be deleted together later.
enum FromAgentDeck {
    static let oldExecutableName = "AgentDeck"
    static let oldBundleID = "app.agentdeck.AgentDeck"
    static let oldSettingsDomain = "app.agentdeck.AgentDeck"
    static let oldAgyKey = "agent-deck"
    static var oldOpencodePlugin: String { Paths.home + "/.config/opencode/plugins/agentdeck.js" }
    static let oldOpencodeHeader = "// Agent Deck: tells the Agent Deck menu bar app what opencode is doing."

    /// Renames ~/Library/Application Support/AgentDeck to the new folder, before the new one is made.
    static func moveDataFolder(to new: URL) {
        let old = new.deletingLastPathComponent().appendingPathComponent("AgentDeck")
        let fm = FileManager.default
        guard !fm.fileExists(atPath: new.path), fm.fileExists(atPath: old.path) else { return }
        try? fm.moveItem(at: old, to: new)
    }

    /// Runs once, at the first launch of the installed app: copies Agent Deck's settings and points
    /// every agent it had connected at this app. Codex asks you to approve the changed hooks again.
    static func moveSettingsAndHooks() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: "movedFromAgentDeck"), !HookInstaller.runsFromTemporaryPlace else { return }

        for (key, value) in defaults.persistentDomain(forName: oldSettingsDomain) ?? [:] where defaults.object(forKey: key) == nil {
            defaults.set(value, forKey: key)
        }

        // HookInstaller recognises hooks that run the old AgentDeck executable as its own,
        // so installing again replaces them with ones that run this app.
        for agent in [AgentKind.claude, .codex] where HookInstaller.isInstalled(agent) {
            try? HookInstaller.install(agent)
        }
        if HookInstaller.statuslineInstalled { try? HookInstaller.installStatusline() }

        if var json = try? JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: HookInstaller.agyHooks))) as? [String: Any],
           json.removeValue(forKey: oldAgyKey) != nil,
           let data = try? JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]) {
            try? data.write(to: URL(fileURLWithPath: HookInstaller.agyHooks), options: .atomic)
            try? HookInstaller.install(.agy)
        }

        if (try? String(contentsOfFile: oldOpencodePlugin, encoding: .utf8))?.hasPrefix(oldOpencodeHeader) == true {
            try? FileManager.default.removeItem(atPath: oldOpencodePlugin)
            try? HookInstaller.install(.opencode)
        }

        defaults.set(true, forKey: "movedFromAgentDeck")
    }

    /// Agent Deck left open sits in the menu bar next to AgentSignal with the same icon and a
    /// different count, and opening it again later starts its setup over. At each launch of the
    /// installed app it is quit; the first time, AgentSignal also offers to move it to the Trash.
    @MainActor static func retireOldApp() {
        guard Store.inAppBundle, !HookInstaller.runsFromTemporaryPlace else { return }
        NSRunningApplication.runningApplications(withBundleIdentifier: oldBundleID).forEach { $0.terminate() }

        let defaults = UserDefaults.standard
        let old = ["/Applications", Paths.home + "/Applications"].map { URL(fileURLWithPath: $0 + "/AgentDeck.app") }
            .first { FileManager.default.fileExists(atPath: $0.path) }
        guard let old, !defaults.bool(forKey: "offeredToTrashAgentDeck") else { return }
        defaults.set(true, forKey: "offeredToTrashAgentDeck")

        let alert = NSAlert()
        alert.messageText = "Move Agent Deck to the Trash?"
        alert.informativeText = "Agent Deck is now AgentSignal. Your sessions, settings and agent hooks have moved over, so the old app isn't needed."
        alert.addButton(withTitle: "Move to Trash")
        alert.addButton(withTitle: "Keep It")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.recycle([old]) }
    }
}
