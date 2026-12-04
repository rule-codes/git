extension Git.Client {
    /// Whether a new repository gets a working tree.
    ///
    /// `omitted` makes a bare repository (`--bare`).
    public enum Worktree: Sendable, Equatable {
        case created
        case omitted
    }
}
