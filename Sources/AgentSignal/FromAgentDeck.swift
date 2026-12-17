import Foundation

/// AgentSignal was called Agent Deck up to version 0.1. This file carries an Agent Deck install
/// over to the new name: its data folder, its settings and the hooks it added to each agent.
/// Everything about the old name lives here, so it can all be deleted together later.
enum FromAgentDeck {
    static let oldExecutableName = "AgentDeck"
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
}
