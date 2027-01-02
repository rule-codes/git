#if Pack
    public import Git
    public import Ordinal

    extension Git.Pack.Resolver {
        public enum Step: Equatable, Hashable {
            case read(Range<Ordinal>)
            case base(Git.Object.ID)
            case object(Git.Pack.Entry)
        }
    }
#endif
