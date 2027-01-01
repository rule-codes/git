#if Pack
    import Byte
    import Git
    import Git_Pack
    import Testing

    @Suite
    struct `Git.Pack.Delta Tests` {
        private typealias Fixture = Git.Pack.Fixture

        @Test
        func `a delta copies from its base and inserts its own bytes`() throws {
            let delta = try Git.Pack.Delta(Fixture.delta(base: 5, size: 7, [0x91, 1, 3, 2, 0x58, 0x59, 0x90, 2]))
            #expect(try delta.apply(to: [Byte](utf8: "abcde")) == [Byte](utf8: "bcdXYab"))
        }

        @Test
        func `a copy without a length copies 65536 bytes`() throws {
            let base = [Byte](repeating: Byte(bitPattern: 7), count: 70_000)
            let delta = try Git.Pack.Delta(Fixture.delta(base: 70_000, size: 65_536, [0x81, 9]))
            #expect(try delta.apply(to: base) == Array(base.prefix(65_536)))
        }

        @Test(arguments: [
            ([5, 3, 0x91, 1], Git.Pack.Delta.Error.truncated),
            ([5, 3, 4, 0x58], .truncated),
            ([5], .truncated),
            ([0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x7f, 1], .truncated),
            ([6, 1, 0x90, 1], .base(6)),
            ([5, 3, 0x91, 4, 3], .copy),
            ([5, 3, 0x91, 6, 1], .copy),
            ([5, 3, 0], .instruction),
            ([5, 3, 0x90, 4], .size(3)),
            ([5, 1, 2, 0x58, 0x58], .size(1)),
            ([5, 3, 0x90, 2], .size(3)),
        ])
        func `a damaged delta throws what is wrong`(_ bytes: [UInt8], _ error: Git.Pack.Delta.Error) {
            #expect(throws: error) {
                try Git.Pack.Delta([Byte](bitPatterns: bytes)).apply(to: [Byte](utf8: "abcde"))
            }
        }

        @Test(arguments: [
            (Git.Pack.Delta.Error.truncated, "it ends inside an instruction or a length"),
            (.base(6), "it is made for a base of 6 bytes, and its base has another length"),
            (.copy, "it copies bytes that its base does not have"),
            (.instruction, "it holds the reserved instruction 0"),
            (.size(3), "its instructions do not give the 3 bytes it states"),
        ])
        func `an error says what is wrong`(_ error: Git.Pack.Delta.Error, _ text: String) {
            #expect(error.description == text)
        }
    }
#endif
