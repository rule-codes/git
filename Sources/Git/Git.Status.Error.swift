extension Git.Status {
    @frozen public enum Error: Swift::Error, Equatable {
        case syntax(Int)
        case code(UInt8, Int)
        case path(Int)
    }
}

extension Git.Status.Error: Swift.Hashable {}
