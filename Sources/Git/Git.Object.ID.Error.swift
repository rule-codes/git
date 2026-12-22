extension Git.Object.ID {
    @frozen public enum Error: Swift::Error, Equatable {
        case invalid(String)
    }
}

extension Git.Object.ID.Error: Swift.Hashable {}
