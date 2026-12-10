extension Git.Ref.Advertisement {
    @frozen public enum Error: Swift::Error, Sendable, Equatable {
        case syntax(Int)
        case object(String)
        case name(String)
    }
}
