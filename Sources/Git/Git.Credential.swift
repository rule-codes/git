extension Git {
    public struct Credential: Sendable, Equatable {
        public let name: Swift.String

        package let password: Swift.String

        public init(name: Swift.String, password: Swift.String) {
            self.name = name
            self.password = password
        }
    }
}

extension Git.Credential: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: Swift.String { "\(name):(hidden)" }

    public var debugDescription: Swift.String { description }

    public var customMirror: Mirror { Mirror(self, children: ["name": name]) }
}

extension Git.Credential: Swift.Hashable {}
