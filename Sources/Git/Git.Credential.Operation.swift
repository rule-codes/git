extension Git.Credential {
    @frozen public enum Operation: Swift.String, Sendable, CaseIterable {
        case get
        case store
        case erase
    }
}
