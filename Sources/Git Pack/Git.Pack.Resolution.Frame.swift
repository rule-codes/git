#if Pack
    import Byte
    import Git

    extension Git.Pack.Resolution {
        struct Frame {
            let place: Int
            let content: [Byte]
            var pending: [Int]
        }
    }
#endif
