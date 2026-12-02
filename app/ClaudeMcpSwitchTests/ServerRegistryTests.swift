import Foundation
import Testing
@testable import ClaudeMcpSwitch

struct ServerRegistryTests {
    @Test func searchMatchesServerNamesAndCommandsWithoutCaseSensitivity() {
        let servers = [
            ManagedServer(name: "ost-builder", config: MCPServerConfig(command: "npx")),
            ManagedServer(name: "documentation", config: MCPServerConfig(command: "python"))
        ]

        #expect(ManagedServerSearch.filter(servers, matching: "OST").map(\.name) == ["ost-builder"])
        #expect(ManagedServerSearch.filter(servers, matching: "PYTHON").map(\.name) == ["documentation"])
    }

    @Test func emptySearchReturnsAllServers() {
        let servers = [
            ManagedServer(name: "first", config: MCPServerConfig(command: "node")),
            ManagedServer(name: "second", config: MCPServerConfig(command: "python"))
        ]

        #expect(ManagedServerSearch.filter(servers, matching: "").map(\.name) == ["first", "second"])
        #expect(ManagedServerSearch.filter(servers, matching: "  ").map(\.name) == ["first", "second"])
    }

    @Test func searchReturnsNoServersWhenNothingMatches() {
        let servers = [
            ManagedServer(name: "first", config: MCPServerConfig(command: "node"))
        ]

        #expect(ManagedServerSearch.filter(servers, matching: "missing").isEmpty)
    }

    @Test func codableRoundTripPreservesServers() throws {
        let registry = ServerRegistry(
            version: 1,
            servers: [
                ManagedServer(
                    id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
                    name: "github",
                    enabled: true,
                    config: MCPServerConfig(
                        command: "npx",
                        args: ["-y", "@modelcontextprotocol/server-github"],
                        env: ["TOKEN": "secret"]
                    ),
                    notes: "seed",
                    createdAt: .distantPast,
                    updatedAt: .distantFuture
                )
            ]
        )

        let data = try JSONEncoder().encode(registry)
        let decoded = try JSONDecoder().decode(ServerRegistry.self, from: data)

        #expect(decoded == registry)
    }
}
