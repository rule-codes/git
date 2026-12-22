extension Git.Ref.Name {
    @frozen public enum Error: Swift::Error, Equatable {
        case invalid(String)
    }
}

extension Git.Ref.Name.Error: Swift.Hashable {}
