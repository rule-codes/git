extension Git.Branch {
    @frozen public enum Error: Swift::Error, Equatable {
        case invalid(String)
    }
}

extension Git.Branch.Error: Swift.Hashable {}
