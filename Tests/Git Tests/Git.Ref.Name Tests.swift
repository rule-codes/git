import Testing

@testable import Git

enum `Git.Ref.Name Tests` {}

extension `Git.Ref.Name Tests` {
    @Suite
    struct Test {
        @Test
        func `qualified reference is accepted`() throws {
            let name = try Git.Ref.Name("refs/heads/main")

            #expect(name.rawValue == "refs/heads/main")
        }

        @Test
        func `a branch is named in full`() throws {
            #expect(try Git.Ref.Name.branch("main").rawValue == "refs/heads/main")
            #expect(try Git.Ref.Name.remote("origin", branch: "main").rawValue == "refs/remotes/origin/main")
        }

        @Test(arguments: ["", "a..b", "a.lock", "a b"])
        func `an invalid branch is rejected`(_ value: String) {
            #expect(throws: Git.Ref.Name.Error.self) { try Git.Ref.Name.branch(value) }
            #expect(throws: Git.Ref.Name.Error.self) { try Git.Ref.Name.remote("origin", branch: value) }
        }

        @Test(arguments: [
            "main", "refs//main", "refs/.main", "refs/main.lock", "refs/main..next",
            "refs/main\\next",
        ])
        func `invalid reference is rejected`(_ value: String) {
            #expect(throws: Git.Ref.Name.Error.self) {
                try Git.Ref.Name(value)
            }
        }
    }
}
