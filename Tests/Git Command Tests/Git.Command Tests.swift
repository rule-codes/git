import Git
import Git_Command
import Path
import Testing

@Suite
struct `Git.Command Tests` {
    private static func effects(_ words: [String], input: String? = nil) -> [Git.Command.Effect]? {
        Git.Command(words: words, input: input)?.effects
    }

    private static let pins = Git.Pathspec("Package.resolved")

    private static let patch = """
        diff --git a/Sources/Shop SQL/Order.swift b/Sources/Shop SQL/Order.swift
        --- a/Sources/Shop SQL/Order.swift\t
        +++ b/Sources/Shop SQL/Order.swift\t
        @@ -1 +1 @@
        -let a = 1
        +++ b/not a header
        diff --git a/Old.swift b/Old.swift
        --- a/Old.swift
        +++ /dev/null
        @@ -1 +0,0 @@
        -let b = 1
        """

    @Test
    func `another program is no git command`() {
        #expect(Git.Command(words: ["swift", "build"]) == nil)
        #expect(Git.Command(words: []) == nil)
    }

    @Test
    func `global options are skipped with their values`() {
        let words = ["git", "-C", "alpha", "-c", "a.b=c", "--git-dir", "x", "--work-tree=y", "--no-pager", "reset", "--hard"]
        let command = Git.Command(words: words)
        #expect(command?.directories.map(\.string) == ["alpha"])
        #expect(command?.effects == [.tree])
    }

    @Test(arguments: [
        ["git", "diff"],
        ["git", "diff", "Package.resolved"],
        ["git", "status"],
        ["git", "commit", "-m", "git reset --hard"],
        ["git", "rm", "-q", "--cached", "Package.resolved"],
        ["git", "add", "Package.resolved", "Sources"],
        ["git", "restore", "--staged", "Package.resolved"],
        ["git", "reset", "HEAD~1"],
        ["git", "stash", "list"],
        ["git", "apply", "--check"],
    ])
    func `a command that leaves the working tree writes nothing`(_ words: [String]) {
        #expect(`Git.Command Tests`.effects(words) == [])
    }

    @Test
    func `mv writes the target and removes the source`() {
        #expect(
            `Git.Command Tests`.effects(["git", "mv", "Old.swift", "New.swift"])
                == [.removes(Git.Pathspec("Old.swift")), .writes(Git.Pathspec("New.swift"))]
        )
    }

    @Test
    func `mv of two files writes them inside the folder`() {
        #expect(
            `Git.Command Tests`.effects(["git", "mv", "a/B.swift", "C.swift", "Sources"])
                == [
                    .removes(Git.Pathspec("a/B.swift")), .writes(Git.Pathspec("Sources/B.swift")),
                    .removes(Git.Pathspec("C.swift")), .writes(Git.Pathspec("Sources/C.swift")),
                ]
        )
    }

    @Test
    func `rm removes its paths`() {
        #expect(`Git.Command Tests`.effects(["git", "rm", "-r", "Sources"]) == [.removes(Git.Pathspec("Sources"))])
    }

    @Test(arguments: [
        ["git", "reset", "--hard", "origin/main"],
        ["git", "checkout", "main"],
        ["git", "checkout", "-b", "next", "origin/main"],
        ["git", "switch", "main"],
        ["git", "pull"],
        ["git", "merge", "origin/main"],
        ["git", "stash", "pop"],
        ["git", "stash", "apply"],
    ])
    func `a command that rewrites the tree says so`(_ words: [String]) {
        #expect(`Git.Command Tests`.effects(words) == [.tree])
    }

    @Test
    func `a stash of paths returns them to what git holds`() {
        #expect(
            `Git.Command Tests`.effects(["git", "stash", "push", "--", "Package.resolved"])
                == [.restores([`Git.Command Tests`.pins], from: .held)]
        )
    }

    @Test(arguments: [
        ["git", "checkout", "--", "Package.resolved"],
        ["git", "-C", "alpha", "checkout", "-q", "Package.resolved"],
        ["git", "checkout", "HEAD", "--", "Package.resolved"],
        ["git", "restore", "Package.resolved"],
        ["git", "restore", "--source=HEAD", "Package.resolved"],
    ])
    func `a file returns to what git holds`(_ words: [String]) {
        #expect(`Git.Command Tests`.effects(words) == [.restores([`Git.Command Tests`.pins], from: .held)])
    }

    @Test
    func `a folder returns to what git holds`() {
        #expect(
            `Git.Command Tests`.effects(["git", "checkout", "--", "Sources"])
                == [.restores([Git.Pathspec("Sources")], from: .held)]
        )
    }

    @Test(arguments: [
        (["git", "checkout", "HEAD~1", "--", "Package.resolved"], "HEAD~1"),
        (["git", "checkout", "origin/main", "Package.resolved"], "origin/main"),
        (["git", "restore", "--source=HEAD~3", "Package.resolved"], "HEAD~3"),
        (["git", "restore", "-s", "origin/main", "--", "Package.resolved"], "origin/main"),
    ])
    func `a file is taken from another commit`(_ words: [String], _ revision: String) {
        #expect(
            `Git.Command Tests`.effects(words)
                == [.restores([`Git.Command Tests`.pins], from: .revision(Git.Revision(revision)))]
        )
    }

    @Test(arguments: [["git", "apply"], ["git", "am"]])
    func `the patch names the files`(_ words: [String]) {
        #expect(
            `Git.Command Tests`.effects(words, input: `Git.Command Tests`.patch)
                == [.writes(Git.Pathspec("Sources/Shop SQL/Order.swift")), .removes(Git.Pathspec("Old.swift"))]
        )
    }

    @Test
    func `a patch in a file is not read`() {
        #expect(`Git.Command Tests`.effects(["git", "apply", "x.diff"], input: `Git.Command Tests`.patch) == [.patch])
    }

    @Test
    func `a quoted name is unquoted`() {
        let text = "--- /dev/null\n+++ \"b/caf\\303\\251.swift\"\n"
        #expect(`Git.Command Tests`.effects(["git", "apply", "-"], input: text) == [.writes(Git.Pathspec("café.swift"))])
    }

    @Test(arguments: [["git", "add", "-f", "Package.resolved"], ["git", "add", "--force", "--", "Package.resolved"]])
    func `a forced add names its paths`(_ words: [String]) {
        #expect(`Git.Command Tests`.effects(words) == [.forces([`Git.Command Tests`.pins])])
    }

    @Test
    func `show names the commit and the path`() {
        #expect(
            `Git.Command Tests`.effects(["git", "show", "HEAD:Package.resolved"])
                == [.shows(`Git.Command Tests`.pins, at: Git.Revision("HEAD"))]
        )
        #expect(
            `Git.Command Tests`.effects(["git", "show", ":Package.resolved"])
                == [.shows(`Git.Command Tests`.pins, at: nil)]
        )
    }

    @Test(arguments: [
        ["git", "restore", "--source", "HEAD~3", "Package.resolved"],
        ["git", "restore", "-sHEAD~3", "Package.resolved"],
    ])
    func `an option takes its value from the next word or its own`(_ words: [String]) {
        #expect(
            `Git.Command Tests`.effects(words)
                == [.restores([`Git.Command Tests`.pins], from: .revision(Git.Revision("HEAD~3")))]
        )
    }

    @Test
    func `am reads the patch from input when it is given as a dash`() {
        #expect(
            `Git.Command Tests`.effects(["git", "am", "-"], input: `Git.Command Tests`.patch)
                == [.writes(Git.Pathspec("Sources/Shop SQL/Order.swift")), .removes(Git.Pathspec("Old.swift"))]
        )
        #expect(`Git.Command Tests`.effects(["git", "am", "x.patch"], input: `Git.Command Tests`.patch) == [.patch])
    }

    @Test
    func `apply strips as many folders as it is told`() {
        let text = "--- /dev/null\n+++ b/New.swift\n"
        #expect(`Git.Command Tests`.effects(["git", "apply", "-p0"], input: text) == [.writes(Git.Pathspec("b/New.swift"))])
    }
}
