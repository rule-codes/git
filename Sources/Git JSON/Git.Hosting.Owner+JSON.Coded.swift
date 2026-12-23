#if JSON
    public import Git
    public import Git_Hosting
    public import JSON

    extension Git.Hosting.Owner: JSON.Coded {

        @usableFromInline
        internal static func named(_ name: String) throws(JSON.Error) -> Git.Hosting.Owner {
            Git.Hosting.Owner(name: name)
        }

        @usableFromInline
        internal static func name(_ owner: borrowing Git.Hosting.Owner) throws(JSON.Error) -> String {
            owner.name
        }

        @inlinable
        public static var coder: Map<String, Git.Hosting.Owner, JSON.Error>.Coder<JSON.String> {
            Map.Coder(upstream: JSON.String(), forward: named, backward: name)
        }
    }
#endif
