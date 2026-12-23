import Git
import Path
import Testing

@testable import Git_Client

extension `Git.Client Tests` {
    @Suite
    struct Discard {
        @Test
        func `a discard drops changed and untracked files and keeps ignored ones`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }
            let source = try Git.Fixture.path(root, "source")
            let client = Git.Client()
            try client.initialize(at: source, worktree: .created)
            _ = try client.bytes(["config", "user.email", "workspace@swift.institute"], at: source)
            _ = try client.bytes(["config", "user.name", "Workspace Tests"], at: source)
            try Git.Fixture.write("kept\n", to: try Git.Fixture.path(source, "Fixture.txt"))
            try Git.Fixture.write(".build/\n", to: try Git.Fixture.path(source, ".gitignore"))
            try client.add(at: source)
            _ = try client.commit(message: "first", at: source)

            try Git.Fixture.write("changed\n", to: try Git.Fixture.path(source, "Fixture.txt"))
            try Git.Fixture.write("new\n", to: try Git.Fixture.path(source, "Untracked.txt"))
            _ = try client.bytes(["init", "--quiet", try Git.Fixture.path(source, ".build").string])
            try client.discard(at: source)

            #expect(try Git.Fixture.read(try Git.Fixture.path(source, "Fixture.txt")) == "kept\n")
            #expect(try client.status(at: source).isEmpty)
            #expect(try client.repository(at: try Git.Fixture.path(source, ".build")))
        }
    }
}
