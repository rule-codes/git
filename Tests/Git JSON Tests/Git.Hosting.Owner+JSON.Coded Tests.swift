#if JSON
    import Git
    import Git_Hosting
    import Git_JSON
    import JSON
    import Testing

    enum `Git.Hosting.Owner+JSON.Coded Tests` {}

    extension `Git.Hosting.Owner+JSON.Coded Tests` {
        @Suite
        struct Test {
            @Test
            func `an owner is coded as its name`() throws {
                let owner = Git.Hosting.Owner(name: "rule-codes")
                #expect(try Git.Hosting.Owner.serialize(owner) == .string("rule-codes"))
                #expect(try Git.Hosting.Owner.deserialize(.string("rule-codes")) == owner)
            }

            @Test
            func `every owner reads back, one without a name too`() throws {
                let owner = Git.Hosting.Owner(name: "")
                #expect(try Git.Hosting.Owner.deserialize(Git.Hosting.Owner.serialize(owner)) == owner)
            }

            @Test
            func `a value that is no text is refused`() {
                #expect(throws: JSON.Error.self) { try Git.Hosting.Owner.deserialize(.number(1)) }
            }
        }
    }
#endif
