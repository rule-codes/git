#if Pack
    public import Byte
    public import Cardinal
    public import Git
    import NIST_FIPS_180
    import Ordinal

    extension Git.Pack {
        public struct Scanner {
            private let limit: Int
            private var table = Table()
            private var checksum = NIST.FIPS.`180`.SHA1.Hasher()
            private var stated: Int?
            private var held: [Byte] = []
            private var start = 0
            private var cursor = 0
            private var inflation: Inflation?
            private var whole: NIST.FIPS.`180`.SHA1.Hasher?
            private var piece: [Byte] = []
            private var failure: Git.Pack.Error?

            public init(limit: Cardinal = 1_073_741_824) {
                self.limit = Int(clamping: limit)
            }
        }
    }

    extension Git.Pack.Scanner {
        private static let trailer = 20
        private static let opening = 12
        private static let portion = 65_536

        private var end: Int { max(held.count - Self.trailer, 0) }

        private var position: Ordinal { Ordinal(UInt(bitPattern: start + cursor)) }

        public mutating func update<Bytes: Swift::Collection>(_ bytes: Bytes) throws(Git.Pack.Error)
        where Bytes.Element == Byte {
            if let failure { throw failure }
            var rest = bytes[...]
            do throws(Git.Pack.Error) {
                while !rest.isEmpty {
                    let hashed = end
                    held.append(contentsOf: rest.prefix(Self.portion))
                    rest = rest.dropFirst(Self.portion)
                    unsafe checksum.update(held.span.extracting(hashed..<end).bytes)
                    try scan()
                    held.removeFirst(cursor)
                    start += cursor
                    cursor = 0
                }
            } catch {
                failure = error
                throw error
            }
        }

        public consuming func finish(memory: Cardinal = 67_108_864) throws(Git.Pack.Error) -> Git.Pack.Resolver {
            if let failure { throw failure }
            guard let stated else { throw .truncated(.zero) }
            guard inflation == nil, table.count == stated else { throw .truncated(inflation?.position ?? position) }
            guard let trailer = NIST.FIPS.`180`.Digest(bytes: held) else { throw .truncated(.zero) }
            let computed = checksum.finalize()
            guard trailer == computed else { throw .checksum(stated: trailer, computed: computed) }
            table.close(at: start)
            return Git.Pack.Resolver(table, checksum: computed, memory: memory, limit: limit)
        }

        private mutating func scan() throws(Git.Pack.Error) {
            while true {
                if inflation != nil {
                    guard try inflate() else { return }
                } else if let stated {
                    guard cursor < end else { return }
                    guard table.count < stated else { throw .trailing(position) }
                    guard try open() else { return }
                } else {
                    guard try begin() else { return }
                }
            }
        }

        private mutating func begin() throws(Git.Pack.Error) -> Bool {
            var reader = Git.Pack.Reader(held[..<end])
            guard let signature = reader.take(4) else { return false }
            guard signature.elementsEqual("PACK".utf8, by: { $0.bitPattern == $1 }) else { throw .signature }
            guard let version = reader.number(UInt32.self), let count = reader.number(UInt32.self) else { return false }
            guard version == 2 || version == 3 else { throw .version(version) }
            stated = Int(clamping: count)
            cursor = Self.opening
            return true
        }

        private mutating func open() throws(Git.Pack.Error) -> Bool {
            let position = position
            guard let header = try Git.Pack.Header(held[cursor..<min(end, cursor + Git.Pack.Header.longest)], at: position) else {
                return false
            }
            try table.append(header, at: start + cursor)
            guard Int(clamping: header.size) <= limit else { throw .limit(position) }
            cursor += Int(clamping: header.length)
            inflation = Git.Pack.Inflation(size: Int(clamping: header.size), at: position)
            if case .whole(let kind) = header.form {
                whole = NIST.FIPS.`180`.SHA1.Hasher(kind: kind, size: Int(clamping: header.size))
            }
            return true
        }

        private mutating func inflate() throws(Git.Pack.Error) -> Bool {
            guard var current = inflation, cursor < end || !current.isWaiting else { return false }
            inflation = nil
            cursor = try current.update(held[cursor..<end], into: &piece, maximum: Self.portion)
            whole?.update(piece)
            piece.removeAll(keepingCapacity: true)
            guard current.isFinished else {
                inflation = current
                return true
            }
            if let name = whole.flatMap({ Git.Pack.Name($0.finalize()) }) { table.name(name) }
            whole = nil
            return true
        }
    }
#endif
