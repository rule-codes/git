import Foundation
import Git
import Git_Client
import Path
import Testing

@Suite
struct `Git.Client.directory Tests` {
    @Test
    func `origin is read among two remotes, with url after other keys and comments`() throws {
        let root = try Git.Fixture.makeRoot()

        defer { Git.Fixture.remove(root) }

        try repository(
            at: root,
            configuration: """
                # a comment
                [core]
                \tbare = false
                [remote "upstream"]
                \turl = https://example.com/upstream.git
                [remote "origin"]
                \t; another comment
                \tfetch = +refs/heads/*:refs/remotes/origin/*
                \tURL = https://example.com/origin.git # trailing
                """
        )
        #expect(Git.Client().origin(containing: root) == "https://example.com/origin.git")
    }

    @Test
    func `a configuration without origin has no url`() throws {
        let root = try Git.Fixture.makeRoot()

        defer { Git.Fixture.remove(root) }

        try repository(
            at: root,
            configuration: """
                [remote "upstream"]
                \turl = https://example.com/upstream.git
                [remote "Origin"]
                \turl = https://example.com/other.git
                """
        )
        #expect(Git.Client().origin(containing: root) == nil)
    }

    @Test
    func `a quoted value keeps comment signs, and carriage returns are dropped`() throws {
        let root = try Git.Fixture.makeRoot()

        defer { Git.Fixture.remove(root) }

        try repository(at: root, configuration: "[remote \"origin\"]\r\n\turl = \"/a #b;c\"  \r\n")
        #expect(Git.Client().origin(containing: root) == "/a #b;c")
    }

    @Test
    func `origin is found from below the top, from a linked worktree and from a submodule`() throws {
        let root = try Git.Fixture.makeRoot()

        defer { Git.Fixture.remove(root) }

        let main = try Git.Fixture.path(root, "main")
        try repository(at: main, configuration: "[remote \"origin\"]\n\turl = https://example.com/owner/name\n")

        let worktree = try Git.Fixture.path(main, ".git/worktrees/linked")
        try make(worktree)
        try Git.Fixture.write("../..\n", to: try Git.Fixture.path(worktree, "commondir"))
        try Git.Fixture.write("ref: refs/heads/main\n", to: try Git.Fixture.path(worktree, "HEAD"))
        let linked = try Git.Fixture.path(root, "linked")
        try make(linked)
        try Git.Fixture.write("gitdir: \(worktree.string)\n", to: try Git.Fixture.path(linked, ".git"))

        let module = try Git.Fixture.path(main, ".git/modules/part")
        try make(module)
        try Git.Fixture.write("ref: refs/heads/main\n", to: try Git.Fixture.path(module, "HEAD"))
        try Git.Fixture.write("[remote \"origin\"]\n\turl = ../part\n", to: try Git.Fixture.path(module, "config"))
        let part = try Git.Fixture.path(main, "part")
        try make(part)
        try Git.Fixture.write("gitdir: ../.git/modules/part\n", to: try Git.Fixture.path(part, ".git"))

        let client = Git.Client()
        #expect(client.origin(containing: try Git.Fixture.path(main, "below/deeper")) == "https://example.com/owner/name")
        #expect(client.origin(containing: linked) == "https://example.com/owner/name")
        #expect(client.origin(containing: part) == "../part")
        #expect(client.origin(containing: root) == nil)
    }

    @Test
    func `a folder git does not hold, up to the top, has no origin`() throws {
        #expect(Git.Client().origin(containing: try Path::Path(validating: "/absent/folder")) == nil)
        #expect(Git.Client().origin(containing: try Path::Path(validating: "absent")) == nil)
    }

    @Test
    func `a folder of git without a configuration, and a git file that names no path, have no origin`() throws {
        let root = try Git.Fixture.makeRoot()

        defer { Git.Fixture.remove(root) }

        try make(try Git.Fixture.path(root, ".git"))
        try Git.Fixture.write("ref: refs/heads/main\n", to: try Git.Fixture.path(root, ".git/HEAD"))
        #expect(Git.Client().origin(containing: root) == nil)

        let part = try Git.Fixture.path(root, "part")
        try make(part)
        try Git.Fixture.write("gitdir: a\u{0}b\n", to: try Git.Fixture.path(part, ".git"))
        #expect(Git.Client().origin(containing: part) == nil)
    }

    @Test
    func `a git file that names no folder is passed over`() throws {
        let root = try Git.Fixture.makeRoot()

        defer { Git.Fixture.remove(root) }

        try repository(at: root, configuration: "[remote \"origin\"]\n\turl = above\n")
        let part = try Git.Fixture.path(root, "part")
        try make(part)
        try Git.Fixture.write("no folder\n", to: try Git.Fixture.path(part, ".git"))
        #expect(Git.Client().origin(containing: part) == "above")
    }

    @Test
    func `a configuration longer than one read is read whole`() throws {
        let root = try Git.Fixture.makeRoot()

        defer { Git.Fixture.remove(root) }

        let comment = Swift.String(repeating: "# a comment\n", count: 1_000)
        try repository(at: root, configuration: comment + "[remote \"origin\"]\n\turl = below\n")
        #expect(Git.Client().origin(containing: root) == "below")
    }

    private func repository(at top: Path::Path, configuration: Swift.String) throws {
        let folder = try Git.Fixture.path(top, ".git")
        try make(folder)
        try Git.Fixture.write("ref: refs/heads/main\n", to: try Git.Fixture.path(folder, "HEAD"))
        try Git.Fixture.write(configuration, to: try Git.Fixture.path(folder, "config"))
    }

    private func make(_ folder: Path::Path) throws {
        try FileManager.default.createDirectory(atPath: folder.string, withIntermediateDirectories: true)
    }
}
