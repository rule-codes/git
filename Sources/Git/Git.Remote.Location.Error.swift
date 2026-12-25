extension Git.Remote.Location {
    @frozen public enum Error: Swift::Error, Equatable {
        case invalid(String)
    }
}

extension Git.Remote.Location.Error: Swift.Hashable {}
