#if Pack
    import Binary
    public import Byte
    public import Cardinal
    public import Git
    import IETF_RFC_1950
    public import NIST_FIPS_180
    public import Ordinal

    extension Git.Pack {
        public struct Writer {
            public let count: Cardinal

            private var end: UInt = 0
            private var objects: UInt = 0
            private var hasher = NIST.FIPS.`180`.SHA1.Hasher()

            public init(count: UInt32, into output: inout [Byte]) {
                self.count = Cardinal(UInt(count))
                write([Byte](utf8: "PACK") + UInt32(2).bytes(endianness: .big) + count.bytes(endianness: .big), into: &output)
            }
        }
    }

    extension Git.Pack.Writer {
        public var position: Ordinal { Ordinal(end) }

        public var written: Cardinal { Cardinal(objects) }

        public mutating func write(_ content: [Byte], kind: Git.Object.Kind, into output: inout [Byte]) throws(Error) {
            try write(content, form: .whole(kind), into: &output)
        }

        public mutating func write(_ content: [Byte], form: Git.Pack.Form, into output: inout [Byte]) throws(Error) {
            try open(form, size: Cardinal(counting: content), into: &output)
            try append(IETF.RFC.`1950`.compress(content), into: &output)
        }

        public mutating func open(_ form: Git.Pack.Form, size: Cardinal, into output: inout [Byte]) throws(Error) {
            guard written < count else { throw .count(stated: count, written: Cardinal(objects + 1)) }
            let header = try [Byte](form, size: size, at: position)
            objects += 1
            write(header, into: &output)
        }

        public mutating func append(_ compressed: [Byte], into output: inout [Byte]) throws(Error) {
            guard objects > 0 else { throw .length(position) }
            write(compressed, into: &output)
        }

        public consuming func finish(into output: inout [Byte]) throws(Error) -> NIST.FIPS.`180`.Digest {
            guard written == count else { throw .count(stated: count, written: written) }
            let checksum = hasher.finalize()
            output += checksum.bytes
            return checksum
        }

        private mutating func write(_ bytes: [Byte], into output: inout [Byte]) {
            hasher.update(bytes)
            output += bytes
            end += UInt(bitPattern: bytes.count)
        }
    }
#endif
