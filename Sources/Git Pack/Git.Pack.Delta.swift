#if Pack
    public import Byte
    public import Cardinal
    public import Git
    import Ordinal

    extension Git.Pack {
        public struct Delta: Sendable, Equatable, Hashable {
            public let base: Cardinal
            public let size: Cardinal

            let instructions: ArraySlice<Byte>

            public init(_ bytes: [Byte]) throws(Error) {
                var reader = Reader(bytes)
                guard let base = reader.length(), let size = reader.length() else { throw .truncated }
                self.base = Cardinal(UInt(bitPattern: base))
                self.size = Cardinal(UInt(bitPattern: size))
                instructions = reader.rest
            }
        }
    }

    extension Git.Pack.Delta {
        public func apply(to content: [Byte]) throws(Error) -> [Byte] {
            guard Int(clamping: base) == content.count else { throw .base(base) }
            let size = Int(clamping: size)
            var result: [Byte] = []
            result.reserveCapacity(min(size, content.count + instructions.count))
            var reader = Git.Pack.Reader(instructions)
            while let instruction = reader.next() {
                if instruction & 0x80 != 0 {
                    guard let (start, count) = reader.copy(instruction) else { throw .truncated }
                    guard start <= content.count, count <= content.count - start else { throw .copy }
                    guard count <= size - result.count else { throw .size(self.size) }
                    result.append(contentsOf: content[start..<(start + count)])
                } else {
                    guard instruction != 0 else { throw .instruction }
                    guard let piece = reader.take(Int(instruction)) else { throw .truncated }
                    guard piece.count <= size - result.count else { throw .size(self.size) }
                    result.append(contentsOf: piece)
                }
            }
            guard result.count == size else { throw .size(self.size) }
            return result
        }

        static func content(
            of instructions: [Byte],
            over base: [Byte],
            limit: Int,
            at position: Ordinal
        ) throws(Git.Pack.Error) -> [Byte] {
            do throws(Error) {
                let delta = try Self(instructions)
                if Int(clamping: delta.size) <= limit { return try delta.apply(to: base) }
            } catch {
                throw .delta(error, at: position)
            }
            throw .limit(position)
        }
    }
#endif
