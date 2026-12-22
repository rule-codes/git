extension Git.Ref.Advertisement {
    @frozen public enum Error: Swift::Error, Equatable {
        case syntax(Int)
        case object(String)
        case name(String)
    }
}

extension Git.Ref.Advertisement.Error: Swift.Hashable {}
