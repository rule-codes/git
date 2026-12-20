extension Git.Commit {
    @frozen public struct Author: Sendable, Equatable, Hashable {
        public let name: Swift.String
        public let address: Swift.String

        public init(name: Swift.String, address: Swift.String) {
            self.name = name
            self.address = address
        }
    }
}
