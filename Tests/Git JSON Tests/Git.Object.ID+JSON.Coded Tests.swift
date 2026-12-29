#if JSON
    import Git
    import Git_JSON
    import JSON
    import Testing

    enum `Git.Object.ID+JSON.Coded Tests` {}

    extension `Git.Object.ID+JSON.Coded Tests` {
        @Suite
        struct Test {
            @Test
            func `an object id is coded as its hex text`() throws {
                let text = "0123456789abcdef0123456789abcdef01234567"
                let id = try Git.Object.ID(text)
                #expect(try Git.Object.ID.serialize(id) == .string(text))
                #expect(try Git.Object.ID.deserialize(.string(text)) == id)
            }

            @Test
            func `a text that is no object id is refused`() {
                #expect(throws: JSON.Error.self) { try Git.Object.ID.deserialize(.string("main")) }
            }
        }
    }
#endif
