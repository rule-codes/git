#if Pack
    public import Byte
    import CRC
    public import Git
    public import NIST_FIPS_180

    extension Git.Pack {
        public struct Index: Sendable, Equatable, Hashable {
            public let entries: [Entry]
            public let checksum: NIST.FIPS.`180`.Digest

            public init(_ bytes: [Byte]) throws(Error) {
                let count = try Self.count(in: bytes)
                entries = try Self.entries(in: bytes, count: count)
                guard let checksum = NIST.FIPS.`180`.Digest(bytes: Array(bytes.suffix(40).prefix(20))) else { throw .truncated }
                self.checksum = checksum
            }
        }
    }

    extension Git.Pack.Index {
        private static let names = 8 + 256 * 4

        private static func count(in bytes: [Byte]) throws(Error) -> Int {
            var reader = Git.Pack.Reader(bytes)
            guard let signature = reader.number(UInt32.self) else { throw .truncated }
            guard signature == 0xff74_4f63 else { throw .signature }
            guard let version = reader.number(UInt32.self) else { throw .truncated }
            guard version == 2 else { throw .version(version) }
            guard bytes.count >= names + 40, let number: UInt32 = bytes.number(at: names - 4) else { throw .truncated }
            let end = bytes.count - 20
            guard let count = Int(exactly: number), count <= (end - 20 - names) / 28 else { throw .truncated }
            guard let stated = NIST.FIPS.`180`.Digest(bytes: Array(bytes[end...])) else { throw .truncated }
            let computed = unsafe NIST.FIPS.`180`.SHA1.digest(bytes.span.extracting(..<end).bytes)
            guard stated == computed else { throw .checksum(stated: stated, computed: computed) }
            return count
        }

        private static func entries(in bytes: [Byte], count: Int) throws(Error) -> [Entry] {
            let checksums = names + 20 * count
            let positions = checksums + 4 * count
            let larges = positions + 4 * count
            let end = bytes.count - 40
            var entries: [Entry] = []
            entries.reserveCapacity(count)
            var used = 0
            for place in 0..<count {
                let start = names + 20 * place
                guard
                    let digest = NIST.FIPS.`180`.Digest(bytes: Array(bytes[start..<(start + 20)])),
                    let checksum: UInt32 = bytes.number(at: checksums + 4 * place),
                    let short: UInt32 = bytes.number(at: positions + 4 * place)
                else { throw .truncated }
                let id = Git.Object.ID(digits: digest.hex)
                if let last = entries.last, last.id.description > id.description { throw .order(id) }
                var position = UInt64(short)
                if short >> 31 == 1 {
                    let large = larges + 8 * Int(short & 0x7fff_ffff)
                    guard large <= end - 8, let long: UInt64 = bytes.number(at: large), long >> 63 == 0 else { throw .position(id) }
                    position = long
                    used += 1
                }
                guard let position = UInt(exactly: position) else { throw .position(id) }
                entries.append(Entry(id: id, checksum: checksum, position: Ordinal(position)))
            }
            guard larges + 8 * used == end else { throw .trailing }
            try check(entries, in: bytes)
            return entries
        }

        private static func check(_ entries: [Entry], in bytes: [Byte]) throws(Error) {
            var counts = Array(repeating: 0, count: 256)
            for entry in entries {
                guard let first = UInt8(entry.id.description.prefix(2), radix: 16) else { continue }
                counts[Int(first)] += 1
            }
            var total = 0
            for first in counts.indices {
                total += counts[first]
                guard let stated: UInt32 = bytes.number(at: 8 + 4 * first), Int(exactly: stated) == total else {
                    throw .count(Byte(bitPattern: UInt8(truncatingIfNeeded: first)))
                }
            }
        }
    }

    extension Git.Pack.Index {
        func check(_ records: [Git.Pack.Record], in bytes: [Byte], checksum: NIST.FIPS.`180`.Digest) throws(Git.Pack.Error) {
            guard self.checksum == checksum else { throw .foreign(self.checksum) }
            let ordered = entries.sorted { $0.position < $1.position }
            for (record, entry) in zip(records, ordered) {
                guard
                    record.position == entry.position,
                    CRC<UInt32>.checksum(bytes[record.start..<record.end], .v42) == entry.checksum
                else { throw .index(record.position) }
            }
            if records.count > ordered.count { throw .index(records[ordered.count].position) }
            if ordered.count > records.count { throw .index(ordered[records.count].position) }
        }

        func check(_ found: [Git.Pack.Entry]) throws(Git.Pack.Error) {
            let ordered = entries.sorted { $0.position < $1.position }
            for (entry, indexed) in zip(found, ordered) where entry.id != indexed.id {
                throw .index(entry.position)
            }
        }
    }
#endif
