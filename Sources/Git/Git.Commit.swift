public import Time

extension Git {
    @frozen public struct Commit: Sendable, Equatable, Hashable {
        public let id: Git.Object.ID
        public let message: Swift.String
        public let author: Git.Commit.Author
        public let time: Time.Instant

        public init(id: Git.Object.ID, message: Swift.String, author: Git.Commit.Author, time: Time.Instant) {
            self.id = id
            self.message = message
            self.author = author
            self.time = time
        }
    }
}
