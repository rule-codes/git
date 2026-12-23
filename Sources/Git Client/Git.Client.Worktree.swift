public import Git

extension Git.Client {
    @frozen public enum Worktree: Equatable {
        case created
        case omitted
    }
}
