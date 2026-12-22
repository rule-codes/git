extension Git.Path {
    @frozen public enum Error: Swift::Error, Equatable {
        case invalid(String)
    }
}

extension Git.Path.Error: Swift.Hashable {}
