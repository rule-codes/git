extension Git.Merge {
    @frozen public enum Mode: Sendable, Equatable {
        case fast
        case any
    }
}
