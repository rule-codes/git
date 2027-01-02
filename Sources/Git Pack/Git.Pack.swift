#if Pack
    public import Byte
    public import Cardinal
    public import Git
    public import NIST_FIPS_180
    import Ordinal

    extension Git {
        public struct Pack: Sendable {
            public let entries: [Entry]
            public let checksum: NIST.FIPS.`180`.Digest

            let bytes: [Byte]
            let places: [Git.Object.ID: Int]

            public init(_ bytes: [Byte], index: Index? = nil, limit: Cardinal = 1_073_741_824) throws(Error) {
                var scanner = Scanner(limit: limit)
                try scanner.update(bytes)
                var resolver = try scanner.finish()
                checksum = resolver.checksum
                if let index { try index.check(resolver.table, in: bytes, checksum: checksum) }
                entries = try Self.entries(of: &resolver, in: bytes, index: index)
                places = Dictionary(zip(entries.map(\.id), entries.indices)) { first, _ in first }
                self.bytes = bytes
                if let index { try index.check(entries) }
            }
        }
    }

    extension Git.Pack {
        public func content(of object: Git.Object.ID) throws(Error) -> [Byte]? {
            guard let place = places[object] else { return nil }
            var rebuild = Rebuild(at: entries[place].position, limit: .max)
            while true {
                switch rebuild.next() {
                case .read(let start): try rebuild.give(bytes[Int(bitPattern: start)...].prefix(65_536))
                case .object(let content, _): return content

                case .base(let id):
                    guard let place = places[id] else { throw .missing([id]) }
                    rebuild.give(at: entries[place].position)
                }
            }
        }

        private static func entries(of resolver: inout Resolver, in bytes: [Byte], index: Index?) throws(Error) -> [Entry] {
            var entries: [Entry] = []
            entries.reserveCapacity(Int(clamping: resolver.count))
            do throws(Error) {
                while let step = try resolver.next() {
                    switch step {
                    case .read(let range): try resolver.give(bytes[Int(bitPattern: range.lowerBound)..<Int(bitPattern: range.upperBound)])
                    case .base: try resolver.lack()
                    case .object(let entry): entries.append(entry)
                    }
                }
            } catch .missing(let objects) {
                let known = Set((index?.entries ?? []).map(\.id))
                let missing = objects.filter { !known.contains($0) }
                throw missing.isEmpty ? .circular(objects) : .missing(missing)
            } catch {
                throw error
            }
            return entries.sorted { $0.position < $1.position }
        }
    }
#endif
