#if Pack
    import Byte
    import Cardinal
    import Git
    import IETF_RFC_1950
    import Ordinal

    extension Git.Pack {
        struct Record {
            let form: Form
            let size: Int
            let start: Int
            let data: Int
            let end: Int
        }
    }

    extension Git.Pack.Record {
        var position: Ordinal { Ordinal(UInt(bitPattern: start)) }

        func content(in bytes: [Byte]) throws(Git.Pack.Error) -> [Byte] {
            try Self.inflate(bytes[data..<end], size: size, at: position).content
        }

        func content(in bytes: [Byte], over base: [Byte], limit: Int = .max) throws(Git.Pack.Error) -> [Byte] {
            let instructions = try content(in: bytes)
            do throws(Git.Pack.Delta.Error) {
                let delta = try Git.Pack.Delta(instructions)
                if Int(clamping: delta.size) <= limit { return try delta.apply(to: base) }
            } catch {
                throw .delta(error, at: position)
            }
            throw .limit(position)
        }

        static func inflate(
            _ bytes: ArraySlice<Byte>,
            size: Int,
            at position: Ordinal
        ) throws(Git.Pack.Error) -> (content: [Byte], end: Int) {
            var decompressor = IETF.RFC.`1950`.Decompressor()
            var content: [Byte] = []
            var rest = bytes
            while !decompressor.isFinished {
                guard !rest.isEmpty else { throw .truncated(position) }
                let piece = rest.prefix(min(size - content.count, rest.count) + 64)
                let room = Cardinal(UInt(bitPattern: size - content.count) + 1)
                do throws(IETF.RFC.`1950`.Error) {
                    rest = rest[try decompressor.update(piece, into: &content, maximum: room)...]
                } catch {
                    throw .compression(error, at: position)
                }
                guard content.count <= size else { throw .length(position) }
            }
            guard content.count == size else { throw .length(position) }
            return (content, rest.startIndex)
        }
    }
#endif
