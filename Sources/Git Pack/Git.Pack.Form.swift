#if Pack
    public import Git
    public import Ordinal

    extension Git.Pack {
        public enum Form: Equatable, Hashable {
            case whole(Git.Object.Kind)
            case offset(Ordinal)
            case name(Git.Object.ID)
        }
    }
#endif
