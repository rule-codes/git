#if Pack
    import Byte
    import Git
    import NIST_FIPS_180

    extension Git.Pack {
        struct Name: Equatable, Hashable {
            let first: UInt64
            let second: UInt64
            let third: UInt32
        }
    }

    extension Git.Pack.Name {
        static let zero = Self(first: 0, second: 0, third: 0)

        init?(_ digest: NIST.FIPS.`180`.Digest) {
            var reader = Git.Pack.Reader(digest.bytes)
            guard
                let first = reader.number(UInt64.self),
                let second = reader.number(UInt64.self),
                let third = reader.number(UInt32.self),
                reader.rest.isEmpty
            else { return nil }
            self.init(first: first, second: second, third: third)
        }

        init?(_ id: Git.Object.ID) {
            guard let digest = NIST.FIPS.`180`.Digest(hex: id.description.lowercased()) else { return nil }
            self.init(digest)
        }
    }

    extension Git.Pack.Name: Comparable {
        static func < (left: Self, right: Self) -> Bool {
            (left.first, left.second, left.third) < (right.first, right.second, right.third)
        }
    }
#endif
