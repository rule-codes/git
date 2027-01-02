#if Pack
    import Byte
    import Cardinal
    import Git
    import Git_Pack
    import Ordinal
    import Testing

    @Suite
    struct `Git.Pack.Resolver Tests` {
        private typealias Fixture = Git.Pack.Fixture
        private typealias Laws = Git.Pack.Laws

        private static let base = [Byte](utf8: "abcde")

        private static func id(_ text: String) -> Git.Object.ID { Git.Object.ID(of: [Byte](utf8: text), kind: .blob) }

        private static func longer(_ text: String, by letter: UInt8) -> [Byte] {
            let count = text.utf8.count
            return Fixture.part(
                7,
                Fixture.delta(base: count, size: count + 1, [0x90, UInt8(count), 1, letter]),
                base: Fixture.name(id(text))
            )
        }

        private static let tree = Fixture.pack([
            longer("abcdeXYZ", by: 0x31), longer("abcdeXY", by: 0x5a), longer("abcdeXY", by: 0x31), longer("abcdeX", by: 0x59),
            longer("abcdeX", by: 0x31), longer("abcde", by: 0x31), longer("abcde", by: 0x58), longer("abcdeXYZ", by: 0x32),
        ])

        @Test(arguments: [0, 6, 14, 67_108_864] as [Cardinal])
        func `objects over a base in another pack are built with any memory`(_ memory: Cardinal) throws {
            let entries = try Laws.entries(of: Self.tree, memory: memory, outside: [Self.id("abcde"): (Self.base, .blob)])
            let texts = ["abcdeXYZ1", "abcdeXYZ", "abcdeXY1", "abcdeXY", "abcdeX1", "abcde1", "abcdeX", "abcdeXYZ2"]
            #expect(entries.map(\.id) == texts.map(Self.id))
            #expect(entries.last?.base == Self.id("abcdeXYZ"))
        }

        @Test(arguments: [0, 40, 67_108_864] as [Cardinal])
        func `a tree of deltas over an object of the pack is built with any memory`(_ memory: Cardinal) throws {
            var parts = [Fixture.part(3, Self.base)]
            for size in 5..<25 {
                let base = "abcde" + String(repeating: "X", count: size - 5)
                parts += [Self.longer(base, by: 0x59), Self.longer(base, by: 0x58)]
            }
            let bytes = Fixture.pack(parts)
            #expect(try Laws.entries(of: bytes, memory: memory).count == 41)
            #expect(try Laws.isStreamed(bytes, portion: 64, memory: memory))
            #expect(try Laws.isStreamed(Fixture.offsets, portion: 64, memory: memory))
        }

        @Test
        func `an object takes the kind of its base in another pack`() throws {
            let id = Git.Object.ID(of: Self.base, kind: .commit)
            let delta = Fixture.part(7, Fixture.delta(base: 5, size: 1, [0x90, 1]), base: Fixture.name(id))
            let entries = try Laws.entries(of: Fixture.pack([delta]), outside: [id: (Self.base, .commit)])
            #expect(entries.map(\.id) == [Git.Object.ID(of: [Byte](utf8: "a"), kind: .commit)])
        }

        @Test
        func `every base that was not found is named`() {
            let missing = ["abcde", "abcdeX", "abcdeXY", "abcdeXYZ"].map(Self.id).sorted { $0.description < $1.description }
            #expect(throws: Git.Pack.Error.missing(missing)) { try Laws.entries(of: Self.tree) }
        }

        @Test
        func `content that is not the base is refused`() {
            let id = Self.id("abcde")
            #expect(throws: Git.Pack.Error.name(id)) {
                try Laws.entries(of: Self.tree, outside: [id: ([Byte](utf8: "abcdX"), .blob)])
            }
            #expect(throws: Git.Pack.Error.name(id)) { try Laws.entries(of: Self.tree, outside: [id: (Self.base, .tag)]) }
        }

        @Test
        func `a part of another length than was asked is refused`() throws {
            var scanner = Git.Pack.Scanner()
            try scanner.update(Fixture.offsets)
            var resolver = try scanner.finish()
            #expect(resolver.count == 10)
            var asked: Range<Ordinal>?
            while asked == nil, let step = try resolver.next() {
                if case .read(let range) = step { asked = range }
            }
            let start = try #require(asked).lowerBound
            #expect(throws: Git.Pack.Error.truncated(start)) { try resolver.give([Byte](utf8: "x")) }
        }
    }
#endif
