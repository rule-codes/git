extension Git.Client {
    @frozen public enum Checkout: Sendable, Equatable {
        case performed
        case skipped
    }
}
