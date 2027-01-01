#if Pack
    public import Byte
    public import Git
    import NIST_FIPS_180

    extension Git.Object.ID {
        public init(of content: [Byte], kind: Git.Object.Kind) {
            var hasher = NIST.FIPS.`180`.SHA1.Hasher()
            hasher.update([Byte](utf8: "\(kind) \(content.count)\0"))
            hasher.update(content)
            self.init(digits: hasher.finalize().hex)
        }
    }
#endif
