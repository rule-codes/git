public import Git

extension Git {

    @frozen public struct Pathspec: Equatable, Hashable, RawRepresentable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }
}

extension Git.Pathspec {
    public init(_ rawValue: String) {
        self.init(rawValue: rawValue)
    }
}
