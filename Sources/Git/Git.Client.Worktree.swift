extension Git.Client {
    @frozen public enum Worktree: Sendable, Equatable {
        case created
        case omitted
    }
}
