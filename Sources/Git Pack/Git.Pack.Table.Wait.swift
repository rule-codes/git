#if Pack
    import Git

    extension Git.Pack.Table {
        struct Wait: Equatable {
            let name: Git.Pack.Name
            let place: UInt32
        }
    }

    extension Git.Pack.Table.Wait: Comparable {
        static func < (left: Self, right: Self) -> Bool {
            (left.name, left.place) < (right.name, right.place)
        }
    }
#endif
