#if Pack
    public import Cardinal
    public import Git
    public import Ordinal

    extension Git.Pack {
        public struct Entry: Sendable, Equatable, Hashable {
            public let id: Git.Object.ID
            public let kind: Git.Object.Kind
            public let position: Ordinal
            public let size: Cardinal
            public let base: Git.Object.ID?
        }
    }
#endif
