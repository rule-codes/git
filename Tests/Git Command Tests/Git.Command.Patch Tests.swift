import Git
import Git_Command
import Path
import Testing

@Suite
struct `Git.Command.Patch Tests` {
    private static func effects(_ text: String, options: [String] = []) -> [Git.Command.Effect]? {
        Git.Command(words: ["git", "apply"] + options, input: text)?.effects
    }

    private static func pathspec(_ text: String) -> Git.Pathspec {
        Git.Pathspec(text)
    }

    private static let rename = "rename from Sources/Old.swift\nrename to Sources/New.swift\n"

    @Test
    func `a rename removes the old name and writes the new one, and a reversed one the other way round`() {
        #expect(
            Self.effects(Self.rename)
                == [.removes(Self.pathspec("Sources/Old.swift")), .writes(Self.pathspec("Sources/New.swift"))]
        )
        #expect(
            Self.effects(Self.rename, options: ["-R"])
                == [.removes(Self.pathspec("Sources/New.swift")), .writes(Self.pathspec("Sources/Old.swift"))]
        )
    }

    @Test
    func `a rename has no a and b before its names, so it strips one folder less`() {
        #expect(
            Self.effects(Self.rename, options: ["-p0"])
                == [.removes(Self.pathspec("Sources/Old.swift")), .writes(Self.pathspec("Sources/New.swift"))]
        )
        #expect(
            Self.effects(Self.rename, options: ["-p2"])
                == [.removes(Self.pathspec("Old.swift")), .writes(Self.pathspec("New.swift"))]
        )
        #expect(Self.effects(Self.rename, options: ["-p3"]) == [])
    }

    @Test
    func `a rename to a name without a rename from one is no rename`() {
        #expect(Self.effects("rename to New.swift\n") == [])
        #expect(
            Self.effects("rename from A\nrename to B\nrename to C\n")
                == [.removes(Self.pathspec("A")), .writes(Self.pathspec("B"))]
        )
    }

    @Test
    func `a reversed patch that adds a file removes it, and one that removes a file writes it`() {
        #expect(Self.effects("--- /dev/null\n+++ b/New.swift\n", options: ["-R"]) == [.removes(Self.pathspec("New.swift"))])
        #expect(Self.effects("--- a/Old.swift\n+++ /dev/null\n", options: ["--reverse"]) == [.writes(Self.pathspec("Old.swift"))])
    }

    @Test(arguments: ["Sources", "Sources/"])
    func `a patch for a folder names its files inside that folder`(_ folder: String) {
        #expect(
            Self.effects("--- a/Old.swift\n+++ b/New.swift\n", options: ["--directory", folder])
                == [.writes(Self.pathspec("Sources/New.swift"))]
        )
    }

    @Test(arguments: ["apply", "am"])
    func `a patch named as an operand is read below the folders of -C`(_ subcommand: String) {
        let files = ["/r/s/a.patch": "--- a/A.c\n+++ b/A.c\n", "/r/s/b.patch": "--- a/B.c\n+++ b/B.c"]
        func effects(_ operands: String...) -> [Git.Command.Effect]? {
            Git.Command(words: ["git", "-C", "/r", "-C", "s", subcommand] + operands, input: "--- a/C.c\n+++ b/C.c\n") { files[$0.description] }?.effects
        }
        let first = Git.Command.Effect.writes(Self.pathspec("A.c"))
        let second = Git.Command.Effect.writes(Self.pathspec("B.c"))
        let third = Git.Command.Effect.writes(Self.pathspec("C.c"))
        #expect(effects("a.patch") == [first])
        #expect(effects("b.patch", "/r/s/a.patch") == [second, first])
        #expect(effects("a.patch", "-") == [first, third])
        #expect(effects() == [third])
        #expect(effects("a.patch", "none.patch") == [.patch])
    }

    @Test
    func `a path is resolved below the folders of -C, and an absolute one stands`() throws {
        let command = try #require(Git.Command(words: ["git", "-C", "/other", "-C", "/r", "-C", "s", "rm", "A.c"]))
        #expect(command.resolved(Self.pathspec("A.c")) == Self.pathspec("/r/s/A.c"))
        #expect(command.resolved(Self.pathspec("/A.c")) == Self.pathspec("/A.c"))
    }

    @Test
    func `a name with fewer folders than are stripped names no file`() {
        #expect(Self.effects("--- a/Old.swift\n+++ b/Old.swift\n", options: ["-p2"]) == [])
    }

    @Test
    func `a file that two parts of a patch change is named once`() {
        let part = "--- a/Old.swift\n+++ b/Old.swift\n"
        #expect(Self.effects(part + part) == [.writes(Self.pathspec("Old.swift"))])
    }

    @Test(arguments: [
        (#""b/a\tb""#, "a\tb"), (#""b/a\nb""#, "a\nb"), (#""b/a\"b""#, "a\"b"), (#""b/a\\b""#, "a\\b"),
        (#""b/\101""#, "A"), (#""b/\0601""#, "01"), (#""b/a\1"#, "a\u{1}"), (#""b/a\"#, "a\\"), (#""b/\18""#, "\u{1}8"), (#""b/\1x2""#, "\u{1}x2"),
        (#""b/a" b"#, "a"), ("b/a\t2026-12-27", "a"),
    ])
    func `a quoted name is read as git writes it, and a plain one ends at a tab`(_ field: String, _ name: String) {
        #expect(Self.effects("--- /dev/null\n+++ \(field)\n") == [.writes(Self.pathspec(name))])
    }
}
