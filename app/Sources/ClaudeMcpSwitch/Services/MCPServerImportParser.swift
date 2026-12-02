import Foundation

struct ParsedMCPServer: Identifiable, Equatable {
    let name: String
    let config: MCPServerConfig

    var id: String { name }
}

enum MCPServerImportParser {
    static func parse(_ input: String, fallbackName: String? = nil) throws -> [ParsedMCPServer] {
        let normalized = normalize(input)
        guard !normalized.isEmpty else { throw MCPServerImportError.emptyInput }
        let object = try decodeObject(normalized)
        let rawServers: [String: Any]

        if let servers = object["mcpServers"] as? [String: Any] {
            rawServers = servers
        } else if let servers = object["servers"] as? [String: Any] {
            rawServers = servers
        } else if object["command"] != nil {
            guard let fallbackName, !fallbackName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw MCPServerImportError.missingName
            }
            rawServers = [fallbackName: object]
        } else if object.count == 1, let entry = object.first, let value = entry.value as? [String: Any] {
            rawServers = [entry.key: value]
        } else {
            throw MCPServerImportError.noServersFound
        }

        guard !rawServers.isEmpty else { throw MCPServerImportError.noServersFound }
        return try rawServers.keys.sorted().map { name in
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedName.isEmpty,
                  let value = rawServers[name] as? [String: Any],
                  let data = try? JSONSerialization.data(withJSONObject: value),
                  let config = try? JSONDecoder().decode(MCPServerConfig.self, from: data),
                  !config.command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw MCPServerImportError.invalidServer(name: name)
            }
            return ParsedMCPServer(name: trimmedName, config: config)
        }
    }

    private static func decodeObject(_ input: String) throws -> [String: Any] {
        var candidates = [input]
        if let start = input.firstIndex(of: "{"), let end = input.lastIndex(of: "}"), start <= end {
            candidates.append(String(input[start...end]))
        }
        for candidate in candidates {
            guard let data = candidate.data(using: .utf8),
                  let value = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else { continue }
            if let object = value as? [String: Any] { return object }
            if let wrappedString = value as? String {
                return try decodeObject(normalize(wrappedString))
            }
        }
        throw MCPServerImportError.invalidJSON
    }

    private static func normalize(_ input: String) -> String {
        var value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let fence = String(repeating: "\u{60}", count: 3)
        if value.hasPrefix(fence) {
            value = value.replacingOccurrences(of: "^" + fence + "[^\\n]*\\n?", with: "", options: .regularExpression)
            value = value.replacingOccurrences(of: "\\n?" + fence + "$", with: "", options: .regularExpression)
        }
        value = value.replacingOccurrences(of: "\\\\\\r?\\n", with: "\n", options: .regularExpression)
        value = value.replacingOccurrences(of: "&#x20;", with: " ", options: .caseInsensitive)
        value = value.replacingOccurrences(of: "&#32;", with: " ", options: .caseInsensitive)
        value = value.replacingOccurrences(of: "&quot;", with: "\"", options: .caseInsensitive)
        value = value.replacingOccurrences(of: "&amp;", with: "&", options: .caseInsensitive)
        value = value.replacingOccurrences(of: "&lt;", with: "<", options: .caseInsensitive)
        value = value.replacingOccurrences(of: "&gt;", with: ">", options: .caseInsensitive)
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

enum MCPServerImportError: LocalizedError {
    case emptyInput
    case invalidJSON
    case noServersFound
    case missingName
    case invalidServer(name: String)

    var errorDescription: String? {
        switch self {
        case .emptyInput: return "Paste an MCP server configuration first."
        case .invalidJSON: return "Could not read this as JSON. Paste a server entry or an mcpServers block."
        case .noServersFound: return "No MCP server entries were found in this configuration."
        case .missingName: return "Enter a server name when pasting a single server configuration."
        case .invalidServer(let name): return "The configuration for " + name + " is missing a valid command or has invalid fields."
        }
    }
}
