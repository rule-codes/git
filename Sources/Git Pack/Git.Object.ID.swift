#if Pack
    public import Byte
    public import Git
    import NIST_FIPS_180

    extension Git.Object.ID {
        public init(of content: [Byte], kind: Git.Object.Kind) {
            var hasher = NIST.FIPS.`180`.SHA1.Hasher(kind: kind, size: content.count)
            hasher.update(content)
            self.init(digits: hasher.finalize().hex)
        }

        init(_ name: Git.Pack.Name) {
            guard let digest = NIST.FIPS.`180`.Digest(bytes: [Byte](name)) else { preconditionFailure("A name has 20 bytes") }
            self.init(digits: digest.hex)
        }
    }
#endif
