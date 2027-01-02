#if Pack
    import Byte
    import Cardinal
    import Git
    import IETF_RFC_1950
    import Ordinal

    extension Git.Pack {
        struct Inflation {
            let position: Ordinal
            let size: Int
            private var count = 0
            private var decompressor = IETF.RFC.`1950`.Decompressor()

            init(size: Int, at position: Ordinal) {
                self.position = position
                self.size = size
            }
        }
    }

    extension Git.Pack.Inflation {
        var isFinished: Bool { decompressor.isFinished }

        var isWaiting: Bool { decompressor.status == .needsInput }

        mutating func update(
            _ bytes: ArraySlice<Byte>,
            into content: inout [Byte],
            maximum: Int = .max
        ) throws(Git.Pack.Error) -> Int {
            let left = size - count
            let piece = bytes.prefix(min(left, bytes.count) + 64)
            let room = left < maximum ? left + 1 : maximum
            let before = content.count
            let end: Int
            do throws(IETF.RFC.`1950`.Error) {
                end = try decompressor.update(piece, into: &content, maximum: Cardinal(UInt(bitPattern: room)))
            } catch {
                throw .compression(error, at: position)
            }
            count += content.count - before
            guard count <= size, !isFinished || count == size else { throw .length(position) }
            return end
        }

        static func content(of bytes: ArraySlice<Byte>, size: Int, at position: Ordinal) throws(Git.Pack.Error) -> [Byte] {
            var inflation = Self(size: size, at: position)
            var content: [Byte] = []
            var rest = bytes
            while !inflation.isFinished {
                guard !rest.isEmpty || !inflation.isWaiting else { throw .truncated(position) }
                rest = rest[try inflation.update(rest, into: &content)...]
            }
            return content
        }
    }
#endif
