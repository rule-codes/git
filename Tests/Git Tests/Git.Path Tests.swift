import Testing

@testable import Git

enum `Git.Path Tests` {}

extension `Git.Path Tests` {
    @Suite
    struct Test {
        @Test(arguments: ["README.md", ".github/metadata.yaml", "Sources/A B/c.swift", "a\u{1}b", "a\\b", ".hidden/..x"])
        func `a path as Git lists it is accepted`(_ value: String) throws {
            #expect(try Git.Path(value).rawValue == value)
            #expect(Git.Path(rawValue: value)?.rawValue == value)
        }

        @Test(arguments: ["", "/a", "a/", "a//b", "./a", "a/./b", "a/..", "../a", "a\u{0}b"])
        func `a path Git would not list is refused`(_ value: String) {
            #expect(throws: Git.Path.Error.invalid(value)) { try Git.Path(value) }
            #expect(Git.Path(rawValue: value) == nil)
        }

        @Test
        func `components split at every slash`() throws {
            #expect(try Git.Path("Sources/Git/Git.swift").components == ["Sources", "Git", "Git.swift"])
        }

        @Test
        func `appending puts the other path below`() throws {
            let path = try Git.Path("Sources").appending(try Git.Path("Git/Git.swift"))
            #expect(path.rawValue == "Sources/Git/Git.swift")
        }

        @Test
        func `within holds for the path itself and what lies below it`() throws {
            let directory = try Git.Path("Sources/Git")
            #expect(try Git.Path("Sources/Git").isWithin(directory))
            #expect(try Git.Path("Sources/Git/Git.swift").isWithin(directory))
            #expect(try !Git.Path("Sources/Gitx/Git.swift").isWithin(directory))
        }

        @Test
        func `paths order as their text`() throws {
            #expect(try Git.Path("a/b") < Git.Path("b"))
        }
    }
}
