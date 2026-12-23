extension Git.Credential.Attributes {
    @frozen public enum Error: Swift::Error, Equatable {
        case line
        case key(Swift.String)
        case value(key: Git.Credential.Attribute.Key)
    }
}

extension Git.Credential.Attributes.Error: Swift.Hashable {}
