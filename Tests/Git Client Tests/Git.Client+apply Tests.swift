import Git
import Path
import Testing

@testable import Git_Client

extension `Git.Client Tests` {
    @Suite
    struct Apply {
        @Test
        func `a staged patch applies to a checkout at the same commit, and to none where the file moved on`() throws {
            let root = try Git.Fixture.makeRoot()
            let source = try Git.Fixture.path(root, "source")
            let patch = try Git.Fixture.path(root, "change.patch")

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: source, worktree: .created)
            _ = try client.bytes(["config", "user.email", "workspace@swift.institute"], at: source)
            _ = try client.bytes(["config", "user.name", "Workspace Tests"], at: source)
            let file = try Git.Fixture.path(source, "Fixture.txt")

            try Git.Fixture.write("first\n", to: file)
            try client.add(at: source)
            let first = try client.commit(message: "first", at: source)
            try Git.Fixture.write("changed\n", to: file)
            try client.add(at: source)
            try Git.Fixture.write(Swift.String(decoding: try client.patch(at: source), as: UTF8.self), to: patch)

            _ = try client.bytes(["reset", "--hard", first.description], at: source)
            try client.apply(patch, at: source)
            #expect(try Git.Fixture.read(file) == "changed\n")
            #expect(try client.staged(at: source) == ["Fixture.txt"])

            _ = try client.bytes(["reset", "--hard", first.description], at: source)
            try Git.Fixture.write("moved on\n", to: file)
            try client.add(at: source)
            _ = try client.commit(message: "moved on", at: source)
            #expect(throws: Git.Client.Error.self) {
                try client.apply(patch, at: source)
            }
            #expect(try Git.Fixture.read(file) == "moved on\n")
            #expect(try client.staged(at: source).isEmpty)
        }
    }
}
