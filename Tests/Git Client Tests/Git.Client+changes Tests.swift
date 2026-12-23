import Git
import Path
import Testing

@testable import Git_Client

extension `Git.Client Tests` {
    @Suite
    struct Changes {
        @Test
        func `the changes since the base hold what is committed and what is not, and none of the other branch`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: root, worktree: .created)
            try client.configure("user.email", "workspace@swift.institute", at: root)
            try client.configure("user.name", "Workspace Tests", at: root)

            try Git.Fixture.write("one\n", to: try Git.Fixture.path(root, "Kept.txt"))
            try Git.Fixture.write("one\n", to: try Git.Fixture.path(root, "Gone.txt"))
            try client.add(at: root)
            let start = try client.commit(message: "start", at: root)

            try Git.Fixture.write("two\n", to: try Git.Fixture.path(root, "Other.txt"))
            try client.add(at: root)
            let other = try client.commit(message: "other", at: root)

            try client.checkout(detached: start, at: root)
            try Git.Fixture.write("two\n", to: try Git.Fixture.path(root, "Committed.txt"))
            try client.add(at: root)
            let mine = try client.commit(message: "mine", at: root)
            try Git.Fixture.write("two\n", to: try Git.Fixture.path(root, "Kept.txt"))
            Git.Fixture.remove(try Git.Fixture.path(root, "Gone.txt"))

            #expect(try client.base(of: mine, and: other, at: root) == start)
            #expect(try client.changes(since: start, at: root) == ["Committed.txt", "Gone.txt", "Kept.txt"])
        }

        @Test
        func `two commits without a shared history have no base`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: root, worktree: .created)
            try client.configure("user.email", "workspace@swift.institute", at: root)
            try client.configure("user.name", "Workspace Tests", at: root)

            try Git.Fixture.write("one\n", to: try Git.Fixture.path(root, "One.txt"))
            try client.add(at: root)
            let first = try client.commit(message: "first", at: root)
            _ = try client.text(["switch", "--orphan", "apart"], at: root)
            try Git.Fixture.write("two\n", to: try Git.Fixture.path(root, "Two.txt"))
            try client.add(at: root)
            let second = try client.commit(message: "second", at: root)

            #expect(try client.base(of: first, and: second, at: root) == nil)
        }
    }
}
