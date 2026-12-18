#if JSON
    import Git
    import Git_JSON
    import JSON
    import Testing

    enum `Git.Path+JSON.Coded Tests` {}

    extension `Git.Path+JSON.Coded Tests` {
        @Suite
        struct Test {
            @Test
            func `a path is coded as its text`() throws {
                let path = try Git.Path(".github/metadata.yaml")
                #expect(Git.Path.serialize(path) == .string(".github/metadata.yaml"))
                #expect(try Git.Path.deserialize(.string(".github/metadata.yaml")) == path)
            }

            @Test
            func `a path Git would not list is refused`() {
                #expect(throws: JSON.Error.self) { try Git.Path.deserialize(.string("/a")) }
            }
        }
    }
#endif
