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

    @Test(arguments: ["-p-1", "-p-9223372036854775808"])
    func `a patch that strips fewer than no folders is refused by git and writes nothing`(_ strip: String) {
        let text = "--- a/Old.swift\n+++ b/Old.swift\nrename from Old.swift\nrename to New.swift\n"
        #expect(`Git.Command Tests`.effects(["git", "apply", strip], input: text) == [])
        #expect(`Git.Command Tests`.effects(["git", "am", strip], input: text) == [])
    }

    @Test(arguments: [
        ["git"],
        ["git", "reset", "--soft", "HEAD~1"],
        ["git", "pull", "--dry-run"],
        ["git", "merge", "--quit"],
        ["git", "rebase", "--quit"],
        ["git", "switch", "-c", "next"],
        ["git", "checkout"],
        ["git", "checkout", "-b", "next"],
        ["git", "checkout", "--"],
        ["git", "mv", "-n", "A", "B"],
        ["git", "mv", "--dry-run", "A", "B"],
        ["git", "mv"],
        ["git", "mv", "A"],
        ["git", "rm", "-n", "A"],
        ["git", "rm", "--dry-run", "A"],
        ["git", "restore"],
        ["git", "restore", "-S", "Package.resolved"],
        ["git", "apply", "--stat", "x.diff"],
        ["git", "apply", "--numstat", "x.diff"],
        ["git", "apply", "--summary", "x.diff"],
        ["git", "apply", "--cached", "x.diff"],
        ["git", "am", "--continue"],
        ["git", "am", "-r"],
        ["git", "am", "--resolved"],
        ["git", "am", "--skip"],
        ["git", "am", "--quit"],
        ["git", "am", "--show-current-patch"],
        ["git", "add", "-f"],
        ["git", "add", "-A"],
        ["git", "add", "-f", "-n", "Package.resolved"],
        ["git", "add", "-f", "--dry-run", "Package.resolved"],
        ["git", "show", "HEAD"],
        ["git", "show", "HEAD:"],
        ["git", "show", ":"],
    ])
    func `a command that git refuses, only reports or keeps to its own records writes nothing`(_ words: [String]) {
        #expect(`Git.Command Tests`.effects(words) == [])
    }

    @Test(arguments: [
        ["git", "reset", "--merge"],
        ["git", "reset", "--keep"],
        ["git", "rebase", "main"],
        ["git", "cherry-pick", "HEAD~1"],
        ["git", "revert", "HEAD"],
        ["git", "switch", "--orphan", "next"],
        ["git", "switch", "-c", "next", "main"],
        ["git", "switch", "-C", "next", "main"],
        ["git", "switch", "--create", "next", "main"],
        ["git", "switch", "--force-create", "next", "main"],
        ["git", "checkout", "--orphan", "next"],
        ["git", "checkout", "-B", "next", "main"],
        ["git", "checkout", "main", "--"],
        ["git", "checkout", "v1.2"],
        ["git", "checkout", "v1.a"],
        ["git", "checkout", ""],
        ["git", "am", "--abort"],
        ["git", "stash"],
        ["git", "stash", "-u"],
        ["git", "stash", "branch", "next"],
        ["git", "stash", "push", "--staged", "Package.resolved"],
        ["git", "stash", "push", "-S", "Package.resolved"],
        ["git", "stash", "push", "-m", "a message"],
        ["git", "stash", "push", "--message", "a message"],
        ["git", "stash", "save", "a message"],
    ])
    func `a command that moves the tree to another state says so`(_ words: [String]) {
        #expect(`Git.Command Tests`.effects(words) == [.tree])
    }

    @Test(arguments: [".", "..", "Sources/", "./main", "../main", ":main", "main*", "main?", "[m]ain", "a/main.swift"])
    func `a checkout of a word that reads as a path returns that path`(_ word: String) {
        #expect(`Git.Command Tests`.effects(["git", "checkout", word]) == [.restores([Git.Pathspec(word)], from: .held)])
    }

    @Test
    func `a restore of both the index and the tree returns the files`() {
        for options in [["-S", "-W"], ["--staged", "--worktree"], ["-SW"]] {
            #expect(
                `Git.Command Tests`.effects(["git", "restore"] + options + ["Package.resolved"])
                    == [.restores([`Git.Command Tests`.pins], from: .held)]
            )
        }
    }

    @Test
    func `mv into a folder keeps the name of the source`() {
        #expect(
            `Git.Command Tests`.effects(["git", "mv", "a/B.swift", "Sources/"])
                == [.removes(Git.Pathspec("a/B.swift")), .writes(Git.Pathspec("Sources/B.swift"))]
        )
        #expect(
            `Git.Command Tests`.effects(["git", "mv", "a/b//", "Sources/"])
                == [.removes(Git.Pathspec("a/b//")), .writes(Git.Pathspec("Sources/b"))]
        )
        #expect(
            `Git.Command Tests`.effects(["git", "mv", "/", "Sources/"])
                == [.removes(Git.Pathspec("/")), .writes(Git.Pathspec("Sources/"))]
        )
    }

    @Test
    func `apply does what it is told beside a report, and a patch that is not at hand is named as one`() {
        #expect(
            `Git.Command Tests`.effects(["git", "apply", "--stat", "--apply"], input: `Git.Command Tests`.patch)
                == [.writes(Git.Pathspec("Sources/Shop SQL/Order.swift")), .removes(Git.Pathspec("Old.swift"))]
        )
        #expect(`Git.Command Tests`.effects(["git", "apply"]) == [.patch])
        #expect(`Git.Command Tests`.effects(["git", "am"]) == [.patch])
    }

    @Test
    func `a forced add of everything forces the whole folder`() {
        #expect(`Git.Command Tests`.effects(["git", "add", "-f", "-A"]) == [.forces([Git.Pathspec(".")])])
        #expect(`Git.Command Tests`.effects(["git", "add", "--force", "--all"]) == [.forces([Git.Pathspec(".")])])
    }

    @Test
    func `show of a stage names its path`() {
        #expect(`Git.Command Tests`.effects(["git", "show", ":1:a"]) == [.shows(Git.Pathspec("a"), at: nil)])
        #expect(`Git.Command Tests`.effects(["git", "show", ":x:a"]) == [.shows(Git.Pathspec("x:a"), at: nil)])
        #expect(`Git.Command Tests`.effects(["git", "show", ":1a"]) == [.shows(Git.Pathspec("1a"), at: nil)])
        #expect(`Git.Command Tests`.effects(["git", "show", "HEAD:1:a"]) == [.shows(Git.Pathspec("1:a"), at: Git.Revision("HEAD"))])
    }

    @Test
    func `a folder that is no path is left out, and one without a value ends the command`() {
        #expect(Git.Command(words: ["git", "-C", "", "pull"]) == Git.Command(directories: [], effects: [.tree]))
        #expect(Git.Command(words: ["git", "-C"]) == Git.Command(directories: [], effects: []))
        #expect(Git.Command(words: ["git", "-c"]) == Git.Command(directories: [], effects: []))
    }

    @Test(arguments: ["-c", "--git-dir", "--work-tree", "--namespace", "--config-env", "--super-prefix"])
    func `the value of a global option is no command`(_ option: String) {
        #expect(`Git.Command Tests`.effects(["git", option, "pull", "status"]) == [])
    }

    @Test
    func `letters after one dash are read apart`() {
        #expect(`Git.Command Tests`.effects(["git", "add", "-vf", "-", "Package.resolved"]) == [.forces([Git.Pathspec("-"), `Git.Command Tests`.pins])])
        #expect(`Git.Command Tests`.effects(["git", "restore", "-qs", "main", "Package.resolved"]) == [.restores([`Git.Command Tests`.pins], from: .revision(Git.Revision("main")))])
    }
}
