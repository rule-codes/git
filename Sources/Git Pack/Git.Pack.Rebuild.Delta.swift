#if Pack
    import Byte
    import Git
    import Ordinal

    extension Git.Pack.Rebuild {
        struct Delta {
            let position: Ordinal
            let instructions: [Byte]
        }
    }
#endif
