#if Pack
    import Byte
    import Git
    import Git_Pack
    import Testing

    @Suite
    struct `Git.Object.ID Tests` {
        @Test(arguments: [
            (Git.Object.Kind.blob, "hello\n", "ce013625030ba8dba906f756967f9e9ca394464a"),
            (.tree, "", "4b825dc642cb6eb9a060e54bf8d69288fbee4904"),
            (.blob, "", "e69de29bb2d1d6434b8b29ae775ad8c2e48c5391"),
        ])
        func `an id is worked out from the kind and the content`(_ kind: Git.Object.Kind, _ content: String, _ id: String) throws {
            #expect(Git.Object.ID(of: [Byte](utf8: content), kind: kind) == (try Git.Object.ID(id)))
        }
    }
#endif
