#if Pack
    import Byte
    import Git
    import NIST_FIPS_180

    extension NIST.FIPS.`180`.SHA1.Hasher {
        init(kind: Git.Object.Kind, size: Int) {
            self.init()
            update([Byte](utf8: "\(kind) \(size)\0"))
        }
    }
#endif
