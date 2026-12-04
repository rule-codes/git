extension Git.Client {
    /// Whether a clone checks out its branch into the working tree.
    ///
    /// `skipped` leaves the working tree empty (`--no-checkout`).
    public enum Checkout: Sendable, Equatable {
        case performed
        case skipped
    }
}
