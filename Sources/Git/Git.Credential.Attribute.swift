extension Git.Credential {
    public struct Attribute: Sendable, Equatable {
        public let key: Key
        public let value: Swift.String

        public init(key: Key, value: Swift.String) throws(Git.Credential.Attributes.Error) {
            guard !value.utf8.contains(where: { $0 == 0 || $0 == 10 || $0 == 13 }) else {
                throw .value(key: key)
            }
            self.key = key
            self.value = value
        }
    }
}

extension Git.Credential.Attribute {
    private var shown: Swift.String {
        switch key {
        case .protocol, .host, .path, .username: value
        default: "(hidden)"
        }
    }
}

extension Git.Credential.Attribute: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: Swift.String { "\(key)=\(shown)" }

    public var debugDescription: Swift.String { description }
}

#if !hasFeature(Embedded)
    extension Git.Credential.Attribute: CustomReflectable {
        public var customMirror: Mirror { Mirror(self, children: ["key": key, "value": shown]) }
    }
#endif

extension Git.Credential.Attribute: Swift.Hashable {}
