import Standard_Library_Extensions_Test_Support
import Testing

@testable import Git

enum `Git.Path Tests` {}

extension `Git.Path Tests` {
    @Suite
    struct Test {
        @Test(arguments: ["README.md", ".github/metadata.yaml", "Sources/A B/c.swift", "a\u{1}b", "a\\b", ".hidden/..x", "...", ".../a", "..a", ".a/a."])
        func `a path as Git lists it is accepted`(_ value: String) throws {
            #expect(try Git.Path(value).rawValue == value)
            #expect(Git.Path(rawValue: value)?.rawValue == value)
        }

        @Test(arguments: ["", "/a", "a/", "a//b", "./a", "a/./b", "a/..", "../a", ".", "..", "a/.", "a/", "/", "./", "a\u{0}b"])
        func `a path Git would not list is refused`(_ value: String) {
            #expect(throws: Git.Path.Error.invalid(value)) { try Git.Path(value) }
            #expect(Git.Path(rawValue: value) == nil)
        }

        @Test
        func `components split at every slash`() {
            #expect(Git.Path("Sources/Git/Git.swift").components == ["Sources", "Git", "Git.swift"])
        }

        @Test
        func `appending puts the other path below`() {
            let path = Git.Path("Sources").appending(Git.Path("Git/Git.swift"))
            #expect(path.rawValue == "Sources/Git/Git.swift")
        }

        @Test
        func `within holds for the path itself and what lies below it`() {
            let directory = Git.Path("Sources/Git")
            #expect(Git.Path("Sources/Git").isWithin(directory))
            #expect(Git.Path("Sources/Git/Git.swift").isWithin(directory))
            #expect(!Git.Path("Sources/Gitx/Git.swift").isWithin(directory))
        }

        @Test
        func `a literal is a path`() {
            let path: Git.Path = "canon/gitignore-\("package").txt"
            #expect(path.rawValue == "canon/gitignore-package.txt")
        }

        @Test
        func `paths order as their text`() {
            #expect(Git.Path("a/b") < Git.Path("b"))
        }

        #if !os(iOS) && !os(tvOS) && !os(watchOS) && !os(visionOS)
            @Test(.hang)
            func `a literal that is no path stops the process`() async {
                await #expect(processExitsWith: .success) { _ = "a" as Git.Path }
                await #expect(processExitsWith: .failure) { _ = "" as Git.Path }
            }
        #endif
    }
}
