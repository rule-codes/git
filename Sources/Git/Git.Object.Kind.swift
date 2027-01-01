extension Git.Object {

    @frozen public enum Kind: String, Equatable, Hashable, CaseIterable {
        case commit
        case tree
        case blob
        case tag
    }
}
