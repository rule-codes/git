#if JSON
    import Git
    import Git_Hosting
    import Git_JSON
    import JSON
    import Testing

    enum `Git.Repository+JSON.Coded Tests` {}

    extension `Git.Repository+JSON.Coded Tests` {
        @Suite
        struct Test {
            @Test
            func `a repository is coded as its owner and name`() throws {
                let repository = Git.Repository(owner: .init(name: "rule-codes"), name: "git")
                #expect(try Git.Repository.serialize(repository) == .string("rule-codes/git"))
                #expect(try Git.Repository.deserialize(.string("rule-codes/git")) == repository)
            }

            @Test(arguments: ["git", "rule-codes/", "/git", "rule-codes/git/issues"])
            func `a text that is not an owner and a name is refused`(text: String) {
                #expect(throws: JSON.Error.self) { try Git.Repository.deserialize(.string(text)) }
            }
        }
    }
#endif
