#if Pack
    import Byte
    import Git
    import Git_Pack
    import Ordinal
    import Testing

    @Suite
    struct `Git.Pack.Rebuild Tests` {
        private typealias Fixture = Git.Pack.Fixture
        private typealias Laws = Git.Pack.Laws

        private static let base = [Byte](utf8: "abcde")
        private static let id = Git.Object.ID(of: base, kind: .blob)

        @Test(arguments: [Git.Pack.Fixture.offsets, Git.Pack.Fixture.names], [1, 50, 100_000])
        func `each object is rebuilt from its position alone`(_ bytes: [Byte], _ portion: Int) throws {
            let pack = try Git.Pack(bytes)
            let places = Dictionary(uniqueKeysWithValues: pack.entries.map { ($0.id, $0.position) })
            for entry in pack.entries {
                let object = try #require(try Laws.object(at: entry.position, of: bytes, portion: portion, places: places))
                #expect(object.kind == entry.kind)
                #expect(Git.Object.ID(of: object.content, kind: object.kind) == entry.id)
            }
        }

        @Test
        func `a base in another pack is followed there`() throws {
            let first = Fixture.pack([Fixture.part(3, Self.base)])
            let delta = Fixture.delta(base: 5, size: 2, [0x90, 2])
            let second = Fixture.pack([Fixture.part(7, delta, base: Fixture.name(Self.id))])
            var rebuild = Git.Pack.Rebuild(at: 12)
            try rebuild.give(Array(second.dropFirst(12)))
            #expect(rebuild.next() == .base(Self.id))
            rebuild.give(at: 12)
            #expect(rebuild.next() == .read(12))
            try rebuild.give(Array(first.dropFirst(12)))
            #expect(rebuild.next() == .object([Byte](utf8: "ab"), .blob))
        }

        @Test
        func `a circle, an early end and an object over the limit are refused`() {
            let delta = Fixture.delta(base: 5, size: 5, [0x90, 5])
            let circle = Fixture.pack([Fixture.part(7, delta, base: Fixture.name(Self.id))])
            #expect(throws: Git.Pack.Error.circular([Self.id])) { try Laws.object(at: 12, of: circle, places: [Self.id: 12]) }
            #expect(throws: Git.Pack.Error.truncated(12)) { try Laws.object(at: 12, of: Array(circle.prefix(20))) }
            var rebuild = Git.Pack.Rebuild(at: 12, limit: 4)
            #expect(throws: Git.Pack.Error.limit(12)) { try rebuild.give(Fixture.part(3, Self.base)) }
        }
    }
#endif
