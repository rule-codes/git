#if Pack
    public import Byte
    public import Cardinal
    public import Git
    public import NIST_FIPS_180

    extension Git {
        public struct Pack: Sendable {
            public let entries: [Entry]
            public let checksum: NIST.FIPS.`180`.Digest

            let bytes: [Byte]
            let records: [Record]
            let bases: [Int?]
            let places: [Git.Object.ID: Int]

            public init(_ bytes: [Byte], index: Index? = nil, limit: Cardinal = 1_073_741_824) throws(Error) {
                let records = try Self.records(in: bytes, limit: Int(clamping: limit))
                checksum = try Self.checksum(of: bytes)
                if let index { try index.check(records, in: bytes, checksum: checksum) }
                var resolution = Resolution(bytes: bytes, records: records, limit: Int(clamping: limit))
                try resolution.run(index: index)
                self.bytes = bytes
                self.records = records
                bases = resolution.bases
                entries = resolution.entries
                places = resolution.places
                if let index { try index.check(entries) }
            }
        }
    }

    extension Git.Pack {
        public func content(of object: Git.Object.ID) throws(Error) -> [Byte]? {
            guard let place = places[object] else { return nil }
            var content: [Byte] = []
            for place in Array(sequence(first: place) { bases[$0] }).reversed() {
                content =
                    if bases[place] == nil {
                        try records[place].content(in: bytes)
                    } else {
                        try records[place].content(in: bytes, over: content)
                    }
            }
            return content
        }
    }
#endif
