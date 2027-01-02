#if Pack
    import Byte
    import Git

    extension Git.Pack.Resolver {
        struct Build {
            var place: Int?
            var base: Git.Pack.Name?
            let kind: Git.Object.Kind
            var places: [Int] = []
            var outside: Git.Pack.Name?
            var content: [Byte]?
        }
    }
#endif
