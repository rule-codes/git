extension Git.Credential {
    @frozen public enum Operation: Swift.String, CaseIterable {
        case get
        case store
        case erase
    }
}
