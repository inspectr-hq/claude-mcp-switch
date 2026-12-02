import Foundation

struct ServerRegistry: Codable, Equatable {
    var version: Int
    var servers: [ManagedServer]

    init(version: Int = 1, servers: [ManagedServer] = []) {
        self.version = version
        self.servers = servers
    }
}

enum ManagedServerSearch {
    static func filter(_ servers: [ManagedServer], matching query: String) -> [ManagedServer] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return servers }

        return servers.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || $0.config.command.localizedCaseInsensitiveContains(query)
        }
    }
}
