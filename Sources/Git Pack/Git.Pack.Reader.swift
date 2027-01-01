#if Pack
    import Binary
    import Byte
    import Git
    import Ordinal

    extension Git.Pack {
        struct Reader {
            private(set) var rest: ArraySlice<Byte>

            init(_ bytes: ArraySlice<Byte>) { rest = bytes }

            init(_ bytes: [Byte]) { rest = bytes[...] }
        }
    }

    extension Git.Pack.Reader {
        var position: Int { rest.startIndex }

        mutating func next() -> UInt8? { rest.popFirst()?.bitPattern }

        mutating func take(_ count: Int) -> ArraySlice<Byte>? {
            guard count >= 0, count <= rest.count else { return nil }
            defer { rest = rest.dropFirst(count) }
            return rest.prefix(count)
        }

        mutating func number<Number: FixedWidthInteger>(_ type: Number.Type = Number.self) -> Number? {
            take(MemoryLayout<Number>.size).flatMap { Number(bytes: $0, endianness: .big) }
        }

        mutating func length(_ first: Int = 0, shift: Int = 0) -> Int? {
            var value = first
            var shift = shift
            while let byte = next() {
                let part = Int(byte & 0x7f)
                guard shift < Int.bitWidth, (part << shift) >> shift == part, part << shift >= 0 else { return nil }
                value |= part << shift
                if byte & 0x80 == 0 { return value }
                shift += 7
            }
            return nil
        }

        mutating func distance() -> Int? {
            guard var byte = next() else { return nil }
            var value = Int(byte & 0x7f)
            while byte & 0x80 != 0 {
                guard value < Int.max >> 7, let following = next() else { return nil }
                byte = following
                value = ((value + 1) << 7) | Int(byte & 0x7f)
            }
            return value
        }

        mutating func copy(_ instruction: UInt8) -> (start: Int, count: Int)? {
            guard let start = sparse(instruction, bits: 0..<4), let count = sparse(instruction, bits: 4..<7) else { return nil }
            guard let start = Int(exactly: start) else { return nil }
            return (start, count == 0 ? 0x10000 : Int(count))
        }

        private mutating func sparse(_ instruction: UInt8, bits: Range<UInt8>) -> UInt32? {
            var value: UInt32 = 0
            for bit in bits where instruction >> bit & 1 == 1 {
                guard let byte = next() else { return nil }
                value |= UInt32(byte) << (8 * UInt32(bit - bits.lowerBound))
            }
            return value
        }
    }
#endif
