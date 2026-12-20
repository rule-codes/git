extension Git.Hosting {
    @frozen public struct Owner: Sendable, Equatable, Hashable {
        public let name: Swift.String

        public init(name: Swift.String) {
            self.name = name
        }
    }
}
