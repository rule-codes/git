#if Pack
    public import Byte
    public import Cardinal
    public import Git
    import NIST_FIPS_180
    public import Ordinal

    extension Git.Pack {
        public struct Header: Equatable, Hashable {
            public let form: Form
            public let size: Cardinal
            public let length: Cardinal
        }
    }

    extension Git.Pack.Header {
        static let longest = 40

        public init?(_ bytes: [Byte], at position: Ordinal) throws(Git.Pack.Error) {
            try self.init(bytes[...], at: position)
        }

        init?(_ bytes: ArraySlice<Byte>, at position: Ordinal) throws(Git.Pack.Error) {
            var reader = Git.Pack.Reader(bytes)
            guard let first = reader.next() else { return nil }
            var size = Int(first & 0x0f)
            if first & 0x80 != 0 {
                guard let length = reader.length(size, shift: 4) else {
                    if reader.rest.isEmpty { return nil }
                    throw .length(position)
                }
                size = length
            }
            guard let form = try Self.form((first >> 4) & 7, from: &reader, at: position) else { return nil }
            self.init(
                form: form,
                size: Cardinal(UInt(bitPattern: size)),
                length: Cardinal(UInt(bitPattern: reader.position - bytes.startIndex))
            )
        }

        private static func form(
            _ kind: UInt8,
            from reader: inout Git.Pack.Reader,
            at position: Ordinal
        ) throws(Git.Pack.Error) -> Git.Pack.Form? {
            switch kind {
            case 1: return .whole(.commit)
            case 2: return .whole(.tree)
            case 3: return .whole(.blob)
            case 4: return .whole(.tag)

            case 6:
                guard let distance = reader.distance() else {
                    if reader.rest.isEmpty { return nil }
                    throw .base(position)
                }
                let start = Int(bitPattern: position)
                guard distance > 0, distance <= start else { throw .base(position) }
                return .offset(Ordinal(UInt(bitPattern: start - distance)))

            case 7:
                guard let name = reader.take(20), let digest = NIST.FIPS.`180`.Digest(bytes: Array(name)) else { return nil }
                return .name(Git.Object.ID(digits: digest.hex))

            default: throw .kind(Byte(bitPattern: kind), at: position)
            }
        }
    }
#endif
