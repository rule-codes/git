#if Pack
    import Byte
    import Cardinal
    import Git
    import Git_Pack
    import NIST_FIPS_180
    import Ordinal

    extension Git.Pack {
        enum Laws {}
    }

    extension Git.Pack.Laws {
        typealias Outside = [Git.Object.ID: (content: [Byte], kind: Git.Object.Kind)]

        static func entries(
            of bytes: [Byte],
            portion: Int = 64,
            memory: Cardinal = 67_108_864,
            outside: Outside = [:]
        ) throws(Git.Pack.Error) -> [Git.Pack.Entry] {
            var scanner = Git.Pack.Scanner()
            for start in stride(from: 0, to: bytes.count, by: portion) {
                try scanner.update(bytes[start..<min(start + portion, bytes.count)])
            }
            var resolver = try scanner.finish(memory: memory)
            var entries: [Git.Pack.Entry] = []
            while let step = try resolver.next() {
                switch step {
                case .read(let range): try resolver.give(part(range, of: bytes))
                case .object(let entry): entries.append(entry)

                case .base(let id):
                    if let base = outside[id] {
                        try resolver.give(base: base.content, kind: base.kind)
                    } else {
                        try resolver.lack()
                    }
                }
            }
            return entries.sorted { $0.position < $1.position }
        }

        static func object(
            at position: Ordinal,
            of bytes: [Byte],
            portion: Int = 64,
            places: [Git.Object.ID: Ordinal] = [:]
        ) throws(Git.Pack.Error) -> (content: [Byte], kind: Git.Object.Kind)? {
            var rebuild = Git.Pack.Rebuild(at: position)
            while true {
                switch rebuild.next() {
                case .read(let start): try rebuild.give(Array(bytes.dropFirst(Int(bitPattern: start)).prefix(portion)))
                case .object(let content, let kind): return (content, kind)

                case .base(let id):
                    guard let place = places[id] else { return nil }
                    rebuild.give(at: place)
                }
            }
        }

        static func isStreamed(_ bytes: [Byte], portion: Int, memory: Cardinal) throws(Git.Pack.Error) -> Bool {
            try entries(of: bytes, portion: portion, memory: memory) == Git.Pack(bytes).entries
        }

        static func isCopied(_ bytes: [Byte]) throws -> Bool {
            let entries = try Git.Pack(bytes).entries
            let ends = entries.dropFirst().map(\.position) + [Ordinal(UInt(bytes.count - 20))]
            var copy: [Byte] = []
            var writer = Git.Pack.Writer(count: UInt32(entries.count), into: &copy)
            for (entry, end) in zip(entries, ends) {
                let part = part(entry.position..<end, of: bytes)
                guard let header = try Git.Pack.Header(part, at: entry.position) else { return false }
                try writer.open(header.form, size: header.size, into: &copy)
                try writer.append(Array(part.dropFirst(Int(clamping: header.length))), into: &copy)
            }
            let checksum = try writer.finish(into: &copy)
            return copy == bytes && Array(bytes.suffix(20)) == checksum.bytes
        }

        static func isWritten(_ objects: [(content: [Byte], kind: Git.Object.Kind)]) throws -> Bool {
            var bytes: [Byte] = []
            var writer = Git.Pack.Writer(count: UInt32(objects.count), into: &bytes)
            for object in objects { try writer.write(object.content, kind: object.kind, into: &bytes) }
            _ = try writer.finish(into: &bytes)
            let pack = try Git.Pack(bytes)
            guard pack.entries.map(\.id) == objects.map({ Git.Object.ID(of: $0.content, kind: $0.kind) }) else { return false }
            return try objects.allSatisfy { object in
                try pack.content(of: Git.Object.ID(of: object.content, kind: object.kind)) == object.content
            }
        }

        private static func part(_ range: Range<Ordinal>, of bytes: [Byte]) -> [Byte] {
            Array(bytes[Int(bitPattern: range.lowerBound)..<Int(bitPattern: range.upperBound)])
        }
    }
#endif
