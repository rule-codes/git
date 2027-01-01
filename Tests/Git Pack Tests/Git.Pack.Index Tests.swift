#if Pack
    import Byte
    import Git
    import Git_Pack
    import NIST_FIPS_180
    import Ordinal
    import Testing

    @Suite
    struct `Git.Pack.Index Tests` {
        private typealias Fixture = Git.Pack.Fixture

        private func entries() throws -> [Fixture.Entry] {
            Fixture.Entry.all(of: try Git.Pack(Fixture.names), in: Fixture.names)
        }

        @Test
        func `an index gives the id, checksum and position of each object`() throws {
            let index = try Git.Pack.Index(Fixture.index(try entries(), pack: Fixture.names))
            #expect(index.checksum.hex == "68520c354eabfa5807b3febc322ec496dbb7a0a2")
            #expect(index.entries.count == 10)
            #expect(index.entries.first?.id.description == "350f2822551f43f17fb28687f317642f63abd3c3")
            #expect(index.entries.first?.position == 12)
            #expect(try Git.Pack(Fixture.names, index: index).entries.count == 10)
        }

        @Test
        func `a large position is read from its own table`() throws {
            var entries = try entries()
            let larges = [UInt64(entries[3].position), UInt64(entries[1].position)]
            entries[3].position = 0x8000_0000
            entries[1].position = 0x8000_0001
            let index = try Git.Pack.Index(Fixture.index(entries, pack: Fixture.names, larges: larges))
            #expect(try Git.Pack(Fixture.names, index: index).entries.count == 10)
        }

        @Test
        func `a position past four gigabytes is kept`() throws {
            var entries = try entries()
            entries[0].position = 0x8000_0000
            let index = try Git.Pack.Index(Fixture.index(entries, pack: Fixture.names, larges: [0x1_2345_6789]))
            #expect(index.entries[0].position == Ordinal(0x1_2345_6789 as UInt))
        }

        @Test
        func `a large position that is not there, or is too large, is refused`() throws {
            var entries = try entries()
            let first = try Git.Object.ID("350f2822551f43f17fb28687f317642f63abd3c3")
            entries[0].position = 0x8000_0001
            #expect(throws: Git.Pack.Index.Error.position(first)) {
                try Git.Pack.Index(Fixture.index(entries, pack: Fixture.names, larges: [1]))
            }
            entries[0].position = 0x8000_0000
            #expect(throws: Git.Pack.Index.Error.position(first)) {
                try Git.Pack.Index(Fixture.index(entries, pack: Fixture.names, larges: [.max]))
            }
        }

        @Test
        func `a large position that no object uses is refused`() throws {
            let bytes = Fixture.index(try entries(), pack: Fixture.names, larges: [1])
            #expect(throws: Git.Pack.Index.Error.trailing) { try Git.Pack.Index(bytes) }
        }

        @Test
        func `ids out of order are refused`() throws {
            let bytes = Fixture.index(Array(try entries().reversed()), pack: Fixture.names)
            let last = try Git.Object.ID("e0ed16a09867bec7e935b0e98315e8fc3b5f6d45")
            #expect(throws: Git.Pack.Index.Error.order(last)) { try Git.Pack.Index(bytes) }
        }

        @Test
        func `a wrong count is refused`() throws {
            let bytes = Fixture.index(try entries(), pack: Fixture.names, count: 10)
            #expect(throws: Git.Pack.Index.Error.count(Byte(bitPattern: 0))) { try Git.Pack.Index(bytes) }
        }

        @Test
        func `a count past the end of the index is refused`() throws {
            let bytes = Fixture.index(try entries(), pack: Fixture.names, count: .max)
            #expect(throws: Git.Pack.Index.Error.truncated) { try Git.Pack.Index(bytes) }
        }

        @Test
        func `an index cut off anywhere is refused`() throws {
            let bytes = Fixture.index(try entries(), pack: Fixture.names)
            for end in bytes.indices {
                #expect(throws: Git.Pack.Index.Error.self) { try Git.Pack.Index(Array(bytes[..<end])) }
            }
        }

        @Test
        func `a changed byte is refused by the checksum`() throws {
            var bytes = Fixture.index(try entries(), pack: Fixture.names)
            let stated = try #require(NIST.FIPS.`180`.Digest(bytes: Array(bytes.suffix(20))))
            bytes[1100] = Byte(bitPattern: bytes[1100].bitPattern ^ 1)
            let computed = NIST.FIPS.`180`.SHA1.digest(Array(bytes.dropLast(20)))
            #expect(throws: Git.Pack.Index.Error.checksum(stated: stated, computed: computed)) { try Git.Pack.Index(bytes) }
        }

        @Test(arguments: [
            ("00000000", Git.Pack.Index.Error.signature), ("ff744f6300000003", .version(3)), ("ff74", .truncated),
            ("ff744f63", .truncated), ("", .truncated),
        ])
        func `another format is refused`(_ hex: String, _ error: Git.Pack.Index.Error) {
            #expect(throws: error) { try Git.Pack.Index(Fixture.bytes(hex)) }
        }

        @Test
        func `an index that differs from its pack is refused`() throws {
            let entries = try entries()
            let first = try #require(entries.indices.first { entries[$0].position == 12 })
            let second = try #require(entries.indices.first { entries[$0].position == 52 })

            var checksum = entries
            checksum[first].checksum ^= 1
            var position = entries
            position[second].position += 1
            var id = entries
            id[9].id[19] = Byte(bitPattern: 0)

            let whole = try Git.Pack(Fixture.names)
            let last = try #require(whole.entries.first { Fixture.name($0.id) == entries[9].id })
            for (changed, place) in [(checksum, 12 as Ordinal), (position, 52), (id, last.position)] {
                let index = try Git.Pack.Index(Fixture.index(changed, pack: Fixture.names))
                #expect(throws: Git.Pack.Error.index(place)) { try Git.Pack(Fixture.names, index: index) }
            }
        }

        @Test
        func `an index with an object less or more than its pack is refused`() throws {
            let entries = try entries()
            let final = try #require(entries.max { $0.position < $1.position })
            let less = try Git.Pack.Index(Fixture.index(entries.filter { $0.position != final.position }, pack: Fixture.names))
            #expect(throws: Git.Pack.Error.index(Ordinal(UInt(final.position)))) { try Git.Pack(Fixture.names, index: less) }

            var extra = try #require(entries.last)
            extra.position = 5000
            let more = try Git.Pack.Index(Fixture.index(entries + [extra], pack: Fixture.names))
            #expect(throws: Git.Pack.Error.index(5000)) { try Git.Pack(Fixture.names, index: more) }
        }

        @Test
        func `the index of another pack is refused`() throws {
            let index = try Git.Pack.Index(Fixture.index(try entries(), pack: Fixture.names))
            #expect(throws: Git.Pack.Error.foreign(index.checksum)) { try Git.Pack(Fixture.offsets, index: index) }
        }

        @Test
        func `an error says what is wrong`() throws {
            let id = try Git.Object.ID("350f2822551f43f17fb28687f317642f63abd3c3")
            let digest = NIST.FIPS.`180`.SHA1.digest([Byte]())
            let hex = "da39a3ee5e6b4b0d3255bfef95601890afd80709"
            let texts: [(Git.Pack.Index.Error, String)] = [
                (.truncated, "The index ends before the objects it counts"),
                (.signature, "The bytes do not start with the signature of an index of version 2"),
                (.version(3), "Version 3 of the index format is not read, only 2"),
                (.trailing, "The index has bytes that belong to no object"),
                (.checksum(stated: digest, computed: digest), "The index states the checksum \(hex), its bytes give \(hex)"),
                (.count(Byte(bitPattern: 7)), "The index counts its objects wrongly at the first byte 7"),
                (.order(id), "The object \(id) stands out of order in the index"),
                (.position(id), "The index gives no usable position for the object \(id)"),
            ]
            for (error, text) in texts { #expect(error.description == text) }
        }
    }
#endif
