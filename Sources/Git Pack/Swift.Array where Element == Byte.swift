#if Pack
    import Binary
    import Byte
    import Cardinal
    import Git
    import Ordinal

    extension Swift.Array where Element == Byte {
        init(_ name: Git.Pack.Name) {
            self = name.first.bytes(endianness: .big) + name.second.bytes(endianness: .big) + name.third.bytes(endianness: .big)
        }

        init(_ form: Git.Pack.Form, size: Cardinal, at position: Ordinal) throws(Git.Pack.Writer.Error) {
            let kind: UInt8
            var base: [Byte] = []
            switch form {
            case .whole(.commit): kind = 1
            case .whole(.tree): kind = 2
            case .whole(.blob): kind = 3
            case .whole(.tag): kind = 4

            case .offset(let start):
                guard start < position, start >= 12 else { throw .base(start) }
                kind = 6
                base = Self(from: Int(bitPattern: start), to: Int(bitPattern: position))

            case .name(let id):
                guard let name = Git.Pack.Name(id) else { throw .name(id) }
                kind = 7
                base = Self(name)
            }
            var rest = UInt(bitPattern: Int(clamping: size))
            self = [Byte(bitPattern: kind << 4 | UInt8(rest & 0x0f) | (rest > 0x0f ? 0x80 : 0))]
            rest >>= 4
            while rest > 0 {
                append(Byte(bitPattern: UInt8(rest & 0x7f) | (rest > 0x7f ? 0x80 : 0)))
                rest >>= 7
            }
            self += base
        }

        private init(from start: Int, to end: Int) {
            let distance = end - start
            self = [Byte(bitPattern: UInt8(distance & 0x7f))]
            var rest = distance >> 7
            while rest > 0 {
                rest -= 1
                append(Byte(bitPattern: UInt8(rest & 0x7f) | 0x80))
                rest >>= 7
            }
            reverse()
        }

        func number<Number: FixedWidthInteger>(at position: Int) -> Number? {
            let end = position + MemoryLayout<Number>.size
            guard position >= 0, end <= count else { return nil }
            return Number(bytes: self[position..<end], endianness: .big)
        }
    }
#endif
