extension Git {
    @frozen public struct Repository: Sendable, Equatable, Hashable {
        public let owner: Git.Hosting.Owner
        public let name: Swift.String

        public init(owner: Git.Hosting.Owner, name: Swift.String) {
            self.owner = owner
            self.name = name
        }
    }
}
