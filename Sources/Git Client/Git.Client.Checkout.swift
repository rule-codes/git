public import Git

extension Git.Client {
    @frozen public enum Checkout: Equatable {
        case performed
        case skipped
    }
}
