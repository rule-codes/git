#if Pack
    import Byte
    import CRC
    import Git
    import Git_Pack
    import Ordinal

    extension Git.Pack.Fixture {
        struct Entry {
            var id: [Byte]
            var checksum: UInt32
            var position: UInt32
        }
    }

    extension Git.Pack.Fixture.Entry {
        init(id: [Byte], part: [Byte], position: UInt32) {
            self.init(id: id, checksum: CRC<UInt32>.checksum(part, .v42), position: position)
        }

        static func all(of pack: Git.Pack, in bytes: [Byte]) -> [Self] {
            let starts = pack.entries.map { Int(bitPattern: $0.position) }
            let ends = starts.dropFirst() + [bytes.count - 20]
            var entries: [Self] = []
            for (entry, (start, end)) in zip(pack.entries, zip(starts, ends)) {
                let id = Git.Pack.Fixture.name(entry.id)
                entries.append(Self(id: id, part: Array(bytes[start..<end]), position: UInt32(start)))
            }
            return entries.sorted { $0.id.lexicographicallyPrecedes($1.id) { $0.bitPattern < $1.bitPattern } }
        }
    }
#endif
