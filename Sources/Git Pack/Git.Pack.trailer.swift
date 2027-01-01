#if Pack
    import Byte
    import Git
    import NIST_FIPS_180
    import Ordinal

    extension Git.Pack {
        static let trailer = 20

        private static let smallest = 9

        static func checksum(of bytes: [Byte]) throws(Error) -> NIST.FIPS.`180`.Digest {
            let end = bytes.count - trailer
            guard let stated = NIST.FIPS.`180`.Digest(bytes: Array(bytes[end...])) else { throw .truncated(.zero) }
            let computed = unsafe NIST.FIPS.`180`.SHA1.digest(bytes.span.extracting(..<end).bytes)
            guard stated == computed else { throw .checksum(stated: stated, computed: computed) }
            return computed
        }

        static func records(in bytes: [Byte], limit: Int) throws(Error) -> [Record] {
            var reader = Reader(bytes.dropLast(trailer))
            guard let signature = reader.take(4) else { throw .truncated(.zero) }
            guard signature.elementsEqual("PACK".utf8, by: { $0.bitPattern == $1 }) else { throw .signature }
            guard let version = reader.number(UInt32.self), let count = reader.number(UInt32.self) else { throw .truncated(.zero) }
            guard version == 2 || version == 3 else { throw .version(version) }
            var records: [Record] = []
            records.reserveCapacity(min(Int(clamping: count), reader.rest.count / smallest))
            var places: [Int: Int] = [:]
            for _ in 0..<count {
                let record = try record(&reader, places: places, limit: limit)
                places[record.start] = records.count
                records.append(record)
            }
            guard reader.rest.isEmpty else { throw .trailing(Ordinal(UInt(bitPattern: reader.position))) }
            return records
        }

        private static func record(_ reader: inout Reader, places: [Int: Int], limit: Int) throws(Error) -> Record {
            let start = reader.position
            let position = Ordinal(UInt(bitPattern: start))
            guard let first = reader.next() else { throw .truncated(position) }
            var size = Int(first & 0x0f)
            if first & 0x80 != 0 {
                guard let length = reader.length(size, shift: 4) else {
                    throw reader.rest.isEmpty ? .truncated(position) : .length(position)
                }
                size = length
            }
            let form = try form((first >> 4) & 7, from: &reader, start: start, places: places)
            guard size <= limit else { throw .limit(position) }
            let data = reader.position
            let end = try Record.inflate(reader.rest, size: size, at: position).end
            reader = Reader(reader.rest[end...])
            return Record(form: form, size: size, start: start, data: data, end: end)
        }

        private static func form(
            _ kind: UInt8,
            from reader: inout Reader,
            start: Int,
            places: [Int: Int]
        ) throws(Error) -> Record.Form {
            let position = Ordinal(UInt(bitPattern: start))
            switch kind {
            case 1: return .whole(.commit)
            case 2: return .whole(.tree)
            case 3: return .whole(.blob)
            case 4: return .whole(.tag)

            case 6:
                guard let distance = reader.distance() else {
                    throw reader.rest.isEmpty ? .truncated(position) : .base(position)
                }
                guard distance > 0, distance <= start, let base = places[start - distance] else { throw .base(position) }
                return .offset(base)

            case 7:
                guard let name = reader.take(trailer), let digest = NIST.FIPS.`180`.Digest(bytes: Array(name)) else {
                    throw .truncated(position)
                }
                return .name(Git.Object.ID(digits: digest.hex))

            default: throw .kind(Byte(bitPattern: kind), at: position)
            }
        }
    }
#endif
