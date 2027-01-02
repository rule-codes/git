#if Pack
    import Byte
    import Git

    extension Git.Pack.Resolver {
        struct Frame {
            let place: Int?
            let name: Git.Pack.Name
            let kind: Git.Object.Kind
            var content: [Byte]?
            var offsets: Range<Int>
            var names: Range<Int>
        }
    }

    extension Git.Pack.Resolver.Frame {
        var isEmpty: Bool { offsets.isEmpty && names.isEmpty }
    }
#endif
