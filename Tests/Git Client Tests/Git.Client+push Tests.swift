import Git
import Path
import Testing

@testable import Git_Client

extension `Git.Client Tests` {
    @Suite
    struct Push {
        @Test
        func `a pushed object is the remote's ref of that name, and a second object is refused there`() throws {
            let root = try Git.Fixture.makeRoot()
            let source = try Git.Fixture.path(root, "source")
            let remote = try Git.Fixture.path(root, "remote.git")

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: source, worktree: .created)
            try client.initialize(at: remote, worktree: .omitted)
            _ = try client.bytes(["config", "user.email", "workspace@swift.institute"], at: source)
            _ = try client.bytes(["config", "user.name", "Workspace Tests"], at: source)

            try Git.Fixture.write("first\n", to: try Git.Fixture.path(source, "Fixture.txt"))
            try client.add(at: source)
            let first = try client.commit(message: "first", at: source)
            try Git.Fixture.write("second\n", to: try Git.Fixture.path(source, "Fixture.txt"))
            try client.add(at: source)
            let second = try client.commit(message: "second", at: source)

            let tag = try Git.Ref.Name("refs/tags/0.1.0")
            try client.push(first, to: remote.string, as: tag, at: source)
            #expect(try client.probe(remote.string, ref: tag).object == first)

            #expect(throws: Git.Client.Error.self) {
                try client.push(second, to: remote.string, as: tag, at: source)
            }
            #expect(try client.probe(remote.string, ref: tag).object == first)
        }
    }
}
