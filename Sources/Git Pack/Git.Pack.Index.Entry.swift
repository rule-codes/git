#if Pack
    public import Git
    public import Ordinal

    extension Git.Pack.Index {
        public struct Entry: Sendable, Equatable, Hashable {
            public let id: Git.Object.ID
            public let checksum: UInt32
            public let position: Ordinal
        }
    }
#endif
