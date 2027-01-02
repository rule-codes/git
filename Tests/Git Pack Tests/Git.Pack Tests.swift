#if Pack
    import Byte
    import Git
    import Git_Pack
    import IETF_RFC_1950
    import NIST_FIPS_180
    import Ordinal
    import Testing

    @Suite
    struct `Git.Pack Tests` {
        private typealias Fixture = Git.Pack.Fixture

        private static let base = [Byte](utf8: "abcde")

        private func ordinal(_ position: Int) -> Ordinal { Ordinal(UInt(position)) }

        @Test(arguments: [Git.Pack.Fixture.offsets, Git.Pack.Fixture.names])
        func `a pack that git wrote gives each kind of object and each delta`(_ bytes: [Byte]) throws {
            let pack = try Git.Pack(bytes)
            #expect(
                pack.entries.map { "\($0.id) \($0.kind) \($0.size)" } == [
                    "350f2822551f43f17fb28687f317642f63abd3c3 tree 29",
                    "43283ed4d6f1d39c1007293bac32acf6f3d12987 commit 186",
                    "94adb72ce4ad9b81a1d5503201bf4ea812d14c4d blob 231",
                    "5150cf381ed7c9d3d9f3e07da8b0dc2e0cb6a163 blob 201",
                    "569f873b673eae5762b2c242450a3d391fb5b75c blob 171",
                    "662b53aec8b01ee77b6999651f7c629ffc73172c tree 29",
                    "9ed56df771397c30094dc31881204d97db5dc56a commit 188",
                    "edf0ede460eaa588a101cc2445b0cda90f3e896f tag 113",
                    "e0ed16a09867bec7e935b0e98315e8fc3b5f6d45 commit 138",
                    "e02d7916c9efc2bb717b972611981e425bcad843 tree 29",
                ]
            )
            let base = try Git.Object.ID("94adb72ce4ad9b81a1d5503201bf4ea812d14c4d")
            #expect(pack.entries.map(\.base) == [nil, nil, nil, base, base, nil, nil, nil, nil, nil])
            let text = (1...70).map { "\($0) " }.joined()
            #expect(try pack.content(of: Git.Object.ID("5150cf381ed7c9d3d9f3e07da8b0dc2e0cb6a163")) == [Byte](utf8: text))
            #expect(try pack.content(of: Git.Object.ID("ce013625030ba8dba906f756967f9e9ca394464a")) == nil)
        }

        @Test
        func `the checksum is the one in the pack`() throws {
            #expect(try Git.Pack(Fixture.names).checksum.hex == "68520c354eabfa5807b3febc322ec496dbb7a0a2")
        }

        @Test
        func `a chain holds both kinds of delta, also before their base`() throws {
            let first = [Byte](utf8: "abcdeX")
            let second = [Byte](utf8: "abcdeXY")
            let third = [Byte](utf8: "abcdeXYZ")
            let middle = Fixture.part(
                7,
                Fixture.delta(base: 6, size: 7, [0x90, 6, 1, 0x59]),
                base: Fixture.name(Git.Object.ID(of: first, kind: .blob))
            )
            let last = Fixture.part(6, Fixture.delta(base: 7, size: 8, [0x90, 7, 1, 0x5a]), base: Fixture.length(middle.count))
            let whole = Fixture.part(3, Self.base)
            let start = Fixture.part(6, Fixture.delta(base: 5, size: 6, [0x90, 5, 1, 0x58]), base: Fixture.length(whole.count))
            let pack = try Git.Pack(Fixture.pack([middle, last, whole, start], version: 3))
            #expect(pack.entries.map(\.id) == [second, third, Self.base, first].map { Git.Object.ID(of: $0, kind: .blob) })
            #expect(try pack.content(of: Git.Object.ID(of: third, kind: .blob)) == third)
        }

        @Test
        func `a base more than 127 bytes back is found`() throws {
            let noise = [Byte](bitPatterns: (0..<400).map { UInt8(truncatingIfNeeded: $0 * $0 * 31 + $0 / 7) })
            let whole = Fixture.part(3, noise)
            let back = whole.count
            try #require(back > 128 && back < 16_512)
            let distance = [Byte(bitPattern: UInt8((back - 128) >> 7) | 0x80), Byte(bitPattern: UInt8((back - 128) & 0x7f))]
            let delta = Fixture.part(6, Fixture.delta(base: 400, size: 2, [0x90, 2]), base: distance)
            let pack = try Git.Pack(Fixture.pack([whole, delta]))
            #expect(pack.entries.last?.base == Git.Object.ID(of: noise, kind: .blob))
        }

        @Test
        func `a long chain is read`() throws {
            var parts = [Fixture.part(3, Self.base)]
            for size in 5..<2005 {
                let count = [UInt8(size & 0xff), UInt8(size >> 8)]
                let delta = Fixture.delta(base: size, size: size + 1, [0xb0] + count + [1, 0x58])
                parts.append(Fixture.part(6, delta, base: Fixture.length(parts[parts.endIndex - 1].count)))
            }
            let pack = try Git.Pack(Fixture.pack(parts))
            #expect(pack.entries.last?.size == 2005)
        }

        @Test
        func `an empty pack and an empty object are read`() throws {
            #expect(try Git.Pack(Fixture.pack([])).entries.isEmpty)
            let pack = try Git.Pack(Fixture.pack([Fixture.part(3, [])]))
            #expect(pack.entries.map(\.id.description) == ["e69de29bb2d1d6434b8b29ae775ad8c2e48c5391"])
        }

        @Test
        func `the same object twice is read twice`() throws {
            let part = Fixture.part(3, Self.base)
            let delta = Fixture.part(
                7,
                Fixture.delta(base: 5, size: 1, [0x90, 1]),
                base: Fixture.name(Git.Object.ID(of: Self.base, kind: .blob))
            )
            #expect(try Git.Pack(Fixture.pack([part, part, delta])).entries.count == 3)
        }

        @Test
        func `a pack cut off anywhere is refused`() {
            for end in Fixture.names.indices {
                #expect(throws: Git.Pack.Error.self) { try Git.Pack(Array(Fixture.names[..<end])) }
            }
        }

        @Test
        func `a pack cut off inside an object names the object`() {
            #expect(throws: Git.Pack.Error.truncated(186)) { try Git.Pack(Array(Fixture.names[..<250])) }
        }

        @Test
        func `any changed byte is refused`() {
            for place in Fixture.offsets.indices {
                var bytes = Fixture.offsets
                bytes[place] = Byte(bitPattern: bytes[place].bitPattern ^ 0x10)
                #expect(throws: Git.Pack.Error.self) { try Git.Pack(bytes) }
            }
        }

        @Test
        func `a wrong checksum is refused`() throws {
            let bytes = Fixture.pack([Fixture.part(3, Self.base)])
            let computed = try #require(NIST.FIPS.`180`.Digest(bytes: Array(bytes.suffix(20))))
            let zero = [Byte](repeating: Byte(bitPattern: 0), count: 20)
            let stated = try #require(NIST.FIPS.`180`.Digest(bytes: zero))
            #expect(throws: Git.Pack.Error.checksum(stated: stated, computed: computed)) {
                try Git.Pack(Array(bytes.dropLast(20)) + zero)
            }
        }

        @Test
        func `another signature or version is refused`() {
            #expect(throws: Git.Pack.Error.signature) { try Git.Pack(Fixture.sealed([Byte](utf8: "KCAP00000000"))) }
            #expect(throws: Git.Pack.Error.version(4)) { try Git.Pack(Fixture.pack([], version: 4)) }
        }

        @Test
        func `a count that differs from the objects is refused`() {
            let part = Fixture.part(3, Self.base)
            #expect(throws: Git.Pack.Error.trailing(ordinal(12))) { try Git.Pack(Fixture.pack([part], count: 0)) }
            #expect(throws: Git.Pack.Error.truncated(ordinal(12 + part.count))) {
                try Git.Pack(Fixture.pack([part], count: 4_294_967_295))
            }
        }

        @Test(arguments: [0, 5] as [UInt8])
        func `an unknown kind is refused`(_ kind: UInt8) {
            #expect(throws: Git.Pack.Error.kind(Byte(bitPattern: kind), at: 12)) {
                try Git.Pack(Fixture.pack([Fixture.part(kind, Self.base)]))
            }
        }

        @Test(arguments: [0, 4, 6, 1_000_000_000])
        func `a length that is not the length of the object is refused`(_ size: Int) {
            #expect(throws: Git.Pack.Error.length(12)) {
                try Git.Pack(Fixture.pack([Fixture.part(3, Self.base, size: size)]))
            }
            #expect(throws: Git.Pack.Error.length(12)) {
                try Git.Pack(Fixture.pack([Fixture.part(3, Self.base, size: size)]), limit: .max)
            }
        }

        @Test
        func `the largest length is refused without reserving it`() {
            let bytes = Fixture.pack([Fixture.part(3, Self.base, size: .max)])
            #expect(throws: Git.Pack.Error.limit(12)) { try Git.Pack(bytes) }
            #expect(throws: Git.Pack.Error.length(12)) { try Git.Pack(bytes, limit: .max) }
        }

        @Test
        func `a length that no number holds is refused`() {
            let bytes = Fixture.pack([Fixture.bytes("bfffffffffffffffffffff7f")])
            #expect(throws: Git.Pack.Error.length(12)) { try Git.Pack(bytes) }
        }

        @Test
        func `content that is no zlib stream is refused`() {
            let bytes = Fixture.pack([Fixture.bytes("35000000000000")])
            #expect(throws: Git.Pack.Error.compression(.invalidCompressionMethod(Byte(bitPattern: 0)), at: 12)) {
                try Git.Pack(bytes)
            }
        }

        @Test(arguments: ["00", "05", "80", "ffffffffffffffffffff7f"])
        func `a distance to no object is refused`(_ distance: String) {
            let whole = Fixture.part(3, Self.base)
            let delta = Fixture.part(6, Fixture.delta(base: 5, size: 5, [0x90, 5]), base: Fixture.bytes(distance))
            #expect(throws: Git.Pack.Error.base(ordinal(12 + whole.count))) { try Git.Pack(Fixture.pack([whole, delta])) }
        }

        @Test
        func `a delta that does not fit its base is refused`() {
            let whole = Fixture.part(3, Self.base)
            let delta = Fixture.part(6, Fixture.delta(base: 6, size: 5, [0x90, 5]), base: Fixture.length(whole.count))
            #expect(throws: Git.Pack.Error.delta(.base(6), at: ordinal(12 + whole.count))) {
                try Git.Pack(Fixture.pack([whole, delta]))
            }
        }

        @Test
        func `an object over the limit is refused`() throws {
            let whole = Fixture.part(3, Self.base)
            let delta = Fixture.part(6, Fixture.delta(base: 5, size: 10, [0x90, 5, 0x90, 5]), base: Fixture.length(whole.count))
            let bytes = Fixture.pack([whole, delta])
            #expect(throws: Git.Pack.Error.limit(12)) { try Git.Pack(bytes, limit: 4) }
            #expect(throws: Git.Pack.Error.limit(ordinal(12 + whole.count))) { try Git.Pack(bytes, limit: 9) }
            #expect(try Git.Pack(bytes, limit: 10).entries.count == 2)
        }

        @Test
        func `a pack that was sent incomplete is refused with the ids it lacks`() {
            let absent = [[Byte](utf8: "one"), [Byte](utf8: "two")].map { Git.Object.ID(of: $0, kind: .blob) }
            let parts = (absent + absent).map {
                Fixture.part(7, Fixture.delta(base: 3, size: 3, [0x90, 3]), base: Fixture.name($0))
            }
            let missing = absent.sorted { $0.description < $1.description }
            #expect(throws: Git.Pack.Error.missing(missing)) { try Git.Pack(Fixture.pack(parts)) }
        }

        @Test
        func `a chain that runs in a circle is refused`() throws {
            let names = ["11", "22"].map { String(repeating: $0, count: 20) }
            let parts = names.reversed().map {
                Fixture.part(7, Fixture.delta(base: 3, size: 3, [0x90, 3]), base: Fixture.bytes($0))
            }
            let bytes = Fixture.pack(parts)
            let index = Fixture.index(
                zip(names, [(12, parts[0]), (12 + parts[0].count, parts[1])]).map { name, place in
                    Fixture.Entry(id: Fixture.bytes(name), part: place.1, position: UInt32(place.0))
                },
                pack: bytes
            )
            let ids = try names.map { name throws(Git.Object.ID.Error) in try Git.Object.ID(name) }
            #expect(throws: Git.Pack.Error.circular(ids)) { try Git.Pack(bytes, index: Git.Pack.Index(index)) }
            #expect(throws: Git.Pack.Error.missing(ids)) { try Git.Pack(bytes) }
        }

        @Test
        func `an error says what is wrong`() throws {
            let id = try Git.Object.ID("350f2822551f43f17fb28687f317642f63abd3c3")
            let digest = NIST.FIPS.`180`.SHA1.digest([Byte]())
            let hex = "da39a3ee5e6b4b0d3255bfef95601890afd80709"
            let texts: [(Git.Pack.Error, String)] = [
                (.truncated(1), "The pack ends inside the part that starts at byte 1"),
                (.signature, "The bytes do not start with PACK"),
                (.version(4), "Version 4 of the pack format is not read, only 2 and 3"),
                (.trailing(1), "Bytes that belong to no object start at byte 1"),
                (.checksum(stated: digest, computed: digest), "The pack states the checksum \(hex), its bytes give \(hex)"),
                (.kind(Byte(bitPattern: 5), at: 1), "The object at byte 1 has the unknown kind 5"),
                (.length(1), "The length stated at byte 1 is not the length of the object"),
                (.limit(1), "The object at byte 1 is larger than the limit"),
                (.compression(.empty, at: 1), "The object at byte 1 cannot be decompressed: Input data is empty"),
                (.base(1), "The delta at byte 1 names a place before it where no object starts"),
                (.delta(.copy, at: 1), "The delta at byte 1 cannot be applied: it copies bytes that its base does not have"),
                (.missing([id, id]), "The pack is incomplete, it lacks [\(id), \(id)]"),
                (.circular([id]), "The pack has deltas that lead back to themselves: [\(id)]"),
                (.index(1), "The index does not agree with the pack at byte 1"),
                (.name(id), "The content given for the object \(id) is not its content"),
                (.foreign(digest), "The index belongs to the pack with the checksum \(hex)"),
            ]
            for (error, text) in texts { #expect(error.description == text) }
        }
    }
#endif
