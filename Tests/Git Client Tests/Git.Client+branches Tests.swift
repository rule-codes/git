import Git
import Path
import Testing

@testable import Git_Client

extension `Git.Client Tests` {
    @Suite
    struct Branches {
        static func repository(_ root: Path::Path, client: Git.Client) throws -> Path::Path {
            let source = try Git.Fixture.path(root, "source")
            try client.initialize(at: source, worktree: .created)
            try client.configure("user.email", "workspace@swift.institute", at: source)
            try client.configure("user.name", "Workspace Tests", at: source)
            _ = try client.bytes(["checkout", "--quiet", "-b", "main"], at: source)
            try Git.Fixture.write("first\n", to: try Git.Fixture.path(source, "Fixture.txt"))
            try client.add(at: source)
            _ = try client.commit(message: "first", at: source)
            return source
        }

        @Test
        func `a branch is switched to, merged fast forward only, and follows its upstream`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }
            let client = Git.Client()
            let source = try Self.repository(root, client: client)
            let first = try client.head(at: source)

            try client.branch("topic", at: first, in: source)
            try client.switch("topic", at: source)
            #expect(try client.branch(at: source) == "topic")
            try Git.Fixture.write("second\n", to: try Git.Fixture.path(source, "Fixture.txt"))
            try client.add(at: source)
            let second = try client.commit(message: "second", at: source)

            try client.switch("main", at: source)
            try client.merge("topic", mode: .fast, at: source)
            #expect(try client.head(at: source) == second)
            #expect(try client.upstream("main", at: source).isEmpty)

            let clone = try Git.Fixture.path(root, "clone")
            try client.clone(source.string, to: clone)
            #expect(try client.upstream("main", at: clone) == "origin/main")
        }

        @Test
        func `diverged branches merge, but not fast forward only`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }
            let client = Git.Client()
            let source = try Self.repository(root, client: client)
            try client.branch("topic", at: try client.head(at: source), in: source)

            try Git.Fixture.write("main\n", to: try Git.Fixture.path(source, "Main.txt"))
            try client.add(at: source)
            _ = try client.commit(message: "on main", at: source)
            try client.switch("topic", at: source)
            try Git.Fixture.write("topic\n", to: try Git.Fixture.path(source, "Topic.txt"))
            try client.add(at: source)
            let topic = try client.commit(message: "on topic", at: source)
            try client.switch("main", at: source)

            #expect(throws: Git.Client.Error.self) {
                try client.merge("topic", mode: .fast, at: source)
            }
            try client.merge("topic", mode: .any, at: source)
            #expect(try client.ancestor(topic, of: try client.head(at: source), at: source))
        }

        @Test
        func `a branch merged as ours is in the history and changes no file`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }
            let client = Git.Client()
            let source = try Self.repository(root, client: client)
            try client.branch("topic", at: try client.head(at: source), in: source)

            try Git.Fixture.write("main\n", to: try Git.Fixture.path(source, "Main.txt"))
            try client.add(at: source)
            let main = try client.commit(message: "on main", at: source)
            try client.switch("topic", at: source)
            try Git.Fixture.write("topic\n", to: try Git.Fixture.path(source, "Topic.txt"))
            try client.add(at: source)
            let topic = try client.commit(message: "on topic", at: source)
            try client.switch("main", at: source)

            try client.merge("topic", mode: .ours, at: source)
            let merged = try client.head(at: source)
            #expect(try client.ancestor(topic, of: merged, at: source))
            #expect(try client.tree(of: merged, at: source) == (try client.tree(of: main, at: source)))
        }

        @Test
        func `the paths are the tracked and the unignored ones, and forcing stages an ignored one`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }
            let client = Git.Client()
            let source = try Self.repository(root, client: client)
            try Git.Fixture.write("Ignored.txt\n", to: try Git.Fixture.path(source, ".gitignore"))
            try Git.Fixture.write("ignored\n", to: try Git.Fixture.path(source, "Ignored.txt"))

            #expect(Set(try client.paths(at: source)) == [".gitignore", "Fixture.txt"])
            try client.add(forcing: ["Ignored.txt"], at: source)
            #expect(try client.staged(at: source) == ["Ignored.txt"])
            try Git.Fixture.write("dashed\n", to: try Git.Fixture.path(source, "--dashed.txt"))
            try client.add(forcing: ["--dashed.txt"], at: source)
            #expect(try client.staged(at: source) == ["--dashed.txt", "Ignored.txt"])
        }

        @Test
        func `a fetch without a destination is read at FETCH_HEAD, and a shallow clone takes its history`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }
            let client = Git.Client()
            let source = try Self.repository(root, client: client)
            try Git.Fixture.write("second\n", to: try Git.Fixture.path(source, "Fixture.txt"))
            try client.add(at: source)
            let second = try client.commit(message: "second", at: source)

            let shallow = try Git.Fixture.path(root, "shallow")
            try client.clone("file://\(source)", depth: .one, to: shallow)
            #expect(try client.shallow(at: shallow))
            try client.unshallow("origin", at: shallow)
            #expect(try !client.shallow(at: shallow))
            #expect(try client.count(of: "HEAD", at: shallow) == 2)

            try client.fetch("origin", ref: try Git.Ref.Name("refs/heads/main"), at: shallow)
            #expect(try client.head("FETCH_HEAD", at: shallow) == second)
        }
    }
}
