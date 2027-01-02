#if Pack
    public import Byte
    public import Git
    public import Ordinal

    extension Git.Pack.Rebuild {
        public enum Step: Equatable, Hashable {
            case read(Ordinal)
            case base(Git.Object.ID)
            case object([Byte], Git.Object.Kind)
        }
    }
#endif
