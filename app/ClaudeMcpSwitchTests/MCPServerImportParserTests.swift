import Foundation
import Testing
@testable import ClaudeMcpSwitch

struct MCPServerImportParserTests {
    @Test func parsesThePastedMCPServersShapeWithEscapedWhitespace() throws {
        let input = #"""
        {\
        &#x20; "mcpServers": {\
        &#x20;   "ost-builder": {\
        &#x20;     "command": "npx",\
        &#x20;     "args": ["-y", "ost-builder", "mcp"]\
        &#x20;   }\
        &#x20; }\
        }
        """#

        let servers = try MCPServerImportParser.parse(input)

        #expect(servers.count == 1)
        #expect(servers[0].name == "ost-builder")
        #expect(servers[0].config == MCPServerConfig(
            command: "npx",
            args: ["-y", "ost-builder", "mcp"]
        ))
    }

    @Test func parsesMultipleServersFromAMarkdownCodeBlock() throws {
        let fence = String(repeating: "\u{60}", count: 3)
        let input = """
        \(fence)json
        {
          "mcpServers": {
            "first": { "command": "node", "args": ["first.js"] },
            "second": { "command": "python", "env": { "MODE": "test" } }
          }
        }
        \(fence)
        """

        let servers = try MCPServerImportParser.parse(input)

        #expect(servers.map(\.name) == ["first", "second"])
        #expect(servers[0].config.args == ["first.js"])
        #expect(servers[1].config.env == ["MODE": "test"])
    }

    @Test func parsesASingleServerConfigWhenANameIsProvided() throws {
        let input = #"{"command":"npx","args":["-y","ost-builder","mcp"]}"#

        let servers = try MCPServerImportParser.parse(input, fallbackName: "ost-builder")

        #expect(servers == [
            ParsedMCPServer(
                name: "ost-builder",
                config: MCPServerConfig(command: "npx", args: ["-y", "ost-builder", "mcp"])
            )
        ])
    }

    @Test func rejectsAnEntryWithoutACommand() {
        let input = #"{"mcpServers":{"broken":{"args":["server.js"]}}}"#
        var didThrow = false

        do {
            _ = try MCPServerImportParser.parse(input)
        } catch {
            didThrow = true
        }

        #expect(didThrow)
    }
}
