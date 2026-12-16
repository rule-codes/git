extension Git {
    @frozen public struct Commit: Sendable, Equatable, Hashable {
        public let id: Git.Object.ID
        public let message: Swift.String

        public init(id: Git.Object.ID, message: Swift.String) {
            self.id = id
            self.message = message
        }
    }
}
