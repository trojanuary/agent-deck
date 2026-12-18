import Foundation
import SQLite3

/// What the Codex app knows about a chat (it calls them threads), read from its local
/// database ~/.codex/state_N.sqlite, read-only. Only the threads and projects tables are read;
/// logins live in auth.json, which this never opens.
enum CodexThreads {
    struct Thread {
        let title: String
        let project: String?        // the Codex app project it belongs to, if any
        let isHelper: Bool          // sub-agents and "Guardian review" threads that Codex starts on its own
    }

    /// The only query AgentSignal runs on Codex's database.
    static let query = """
        SELECT t.title, t.name, t.source, p.name
        FROM threads t LEFT JOIN projects p ON p.id = t.project_id WHERE t.id = ?
        """

    static func thread(id: String, home: String) -> Thread? {
        guard let path = database(in: home) else { return nil }
        var db: OpaquePointer?
        guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else { return nil }
        defer { sqlite3_close(db) }
        sqlite3_busy_timeout(db, 200)

        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK else { return nil }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_text(statement, 1, id, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        guard sqlite3_step(statement) == SQLITE_ROW else { return nil }

        func text(_ i: Int32) -> String? {
            sqlite3_column_text(statement, i).map { String(cString: $0) }.flatMap { $0.isEmpty ? nil : $0 }
        }
        let source = text(2) ?? ""
        return Thread(title: text(1) ?? text(0) ?? "", project: text(3),
                      isHelper: source.contains("subagent") || source.contains("guardian"))
    }

    static func hasDatabase(in home: String) -> Bool { database(in: home) != nil }

    /// state_5.sqlite today; the number goes up when Codex changes its format.
    private static func database(in home: String) -> String? {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: home)) ?? []
        return files.filter { $0.hasPrefix("state_") && $0.hasSuffix(".sqlite") }
            .max { $0.localizedStandardCompare($1) == .orderedAscending }
            .map { home + "/" + $0 }
    }

    /// Chats you start in the Codex app without picking a project get a throwaway folder,
    /// ~/Documents/Codex/<date>/<first words>. They all go in one "Codex chats" project.
    static func isLooseChat(folder: String) -> Bool {
        folder.hasPrefix(Paths.home + "/Documents/Codex/")
    }
}
