import Path
import Testing

@testable import Git

extension `Git.Client Tests` {
    @Suite
    struct History {
        @Test
        func `the commits of a range come oldest first with their messages, patches and files`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: root, worktree: .created)
            try client.configure("user.email", "workspace@swift.institute", at: root)
            try client.configure("user.name", "Workspace Tests", at: root)
            #expect(try !client.shallow(at: root))

            let file = try Git.Fixture.path(root, "Fixture.txt")
            try Git.Fixture.write("one\n", to: file)
            try client.add(at: root)
            let first = try client.commit(message: "first", at: root)
            try Git.Fixture.write("one\ntwo\n", to: file)
            try client.add(at: root)
            let second = try client.commit(message: "second\n\nWith a body.", at: root)
            try Git.Fixture.write("two\n", to: file)
            try client.add(at: root)
            let third = try client.commit(message: "third", at: root)

            let commits = try client.commits(after: first, through: third, at: root)
            #expect(commits.map(\.id) == [second, third])
            #expect(commits.map(\.message).first?.hasPrefix("second\n\nWith a body.") == true)
            #expect(commits.map(\.message).last?.hasPrefix("third") == true)

            let patch = Swift.String(decoding: try client.patch(of: third, at: root), as: UTF8.self)
            #expect(patch.contains("@@ -1 +0,0 @@\n-one\n"))
            #expect(try client.contents(of: "Fixture.txt", at: second, in: root) == Array("one\ntwo\n".utf8))
            #expect(try client.contents(of: "Missing.txt", at: second, in: root) == nil)
            #expect(try client.parent(of: third, at: root) == second)
            #expect(try client.parent(of: first, at: root) == nil)
        }
    }
}
