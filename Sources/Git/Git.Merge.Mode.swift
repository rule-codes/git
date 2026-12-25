extension Git.Merge {
    @frozen public enum Mode: Equatable {
        case fast
        case any
        case ours
    }
}
