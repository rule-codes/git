public import Git

extension Git.Hosting {
    @frozen public struct Owner: Equatable, Hashable {
        public let name: Swift.String

        public init(name: Swift.String) {
            self.name = name
        }
    }
}
