import Git
import Path
import Testing
import Time

@testable import Git_Client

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
            #expect(commits.map(\.author) == Array(repeating: Git.Commit.Author(name: "Workspace Tests", address: "workspace@swift.institute"), count: 2))

            let patch = Swift.String(decoding: try client.patch(of: third, at: root), as: UTF8.self)
            #expect(patch.contains("@@ -1 +0,0 @@\n-one\n"))
            #expect(try client.contents(of: "Fixture.txt", at: second, in: root) == Array("one\ntwo\n".utf8))
            #expect(try client.contents(of: "Missing.txt", at: second, in: root) == nil)
            #expect(try client.parent(of: third, at: root) == second)
            #expect(try client.parent(of: first, at: root) == nil)
        }

        @Test
        func `the files of a commit come in one answer, without those it lacks`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: root, worktree: .created)
            try client.configure("user.email", "workspace@swift.institute", at: root)
            try client.configure("user.name", "Workspace Tests", at: root)
            let texts: [Git.Path: Swift.String] = ["One file.txt": "one\n", "Empty.txt": "", "Zero.txt": "a\u{0}b missing"]
            for (path, text) in texts { try Git.Fixture.write(text, to: try Git.Fixture.path(root, "\(path)")) }
            try client.add(at: root)
            let commit = try client.commit(message: "files", at: root)
            try Git.Fixture.write("later\n", to: try Git.Fixture.path(root, "One file.txt"))

            let paths: [Git.Path] = ["Zero.txt", "Missing.txt", "Empty.txt", "One file.txt"]
            #expect(try client.contents(of: paths, at: commit, in: root) == texts.mapValues { Array($0.utf8) })
            #expect(try client.contents(of: [Git.Path](), at: commit, in: root).isEmpty)
        }

        @Test
        func `the parents of each commit come with it, both of a merge and none of the first`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: root, worktree: .created)
            try client.configure("user.email", "workspace@swift.institute", at: root)
            try client.configure("user.name", "Workspace Tests", at: root)
            func commit(_ name: Swift.String) throws -> Git.Object.ID {
                try Git.Fixture.write("\(name)\n", to: try Git.Fixture.path(root, "\(name).txt"))
                try client.add(at: root)
                return try client.commit(message: name, at: root)
            }
            let first = try commit("first")
            let side = try commit("side")
            try client.checkout(detached: first, at: root)
            let main = try commit("main")
            try client.merge(side.description, mode: .any, at: root)
            let merge = try client.head(at: root)

            #expect(try client.parents(limit: 10, at: root) == [merge: [main, side], side: [first], main: [first], first: []])
            #expect(try client.parents(limit: 1, at: root) == [merge: [main, side]])
        }

        @Test
        func `the commits of one file come newest first with their author and time, across a rename`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: root, worktree: .created)
            try client.configure("user.email", "author@example.com", at: root)
            try client.configure("user.name", "An Author", at: root)

            let draft = try Git.Fixture.path(root, "Draft.txt")
            let other = try Git.Fixture.path(root, "Other.txt")
            try Git.Fixture.write("first round\n", to: draft)
            try client.add(at: root)
            let first = try client.commit(message: "first round", at: root)
            try Git.Fixture.write("unrelated\n", to: other)
            try client.add(at: root)
            _ = try client.commit(message: "another file", at: root)
            try Git.Fixture.move(draft, to: try Git.Fixture.path(root, "Renamed.txt"))
            try client.add(at: root)
            let renamed = try client.commit(message: "rename", at: root)
            try Git.Fixture.write("first round\nsecond round\n", to: try Git.Fixture.path(root, "Renamed.txt"))
            try client.add(at: root)
            let second = try client.commit(message: "second round", at: root)

            let commits = try client.commits(of: "Renamed.txt", at: root)
            try #require(commits.map(\.id) == [second, renamed, first])
            #expect(commits.allSatisfy { $0.author == Git.Commit.Author(name: "An Author", address: "author@example.com") })
            #expect(commits[0].time >= commits[2].time)
            #expect(commits[0].time.seconds > 1_700_000_000)
            #expect(try client.contents(of: "Draft.txt", at: first, in: root) == Array("first round\n".utf8))
        }
    }
}
