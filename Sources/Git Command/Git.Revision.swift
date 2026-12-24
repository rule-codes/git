public import Git

extension Git {

    @frozen public struct Revision: Equatable, Hashable, RawRepresentable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }
}

extension Git.Revision {
    public init(_ rawValue: String) {
        self.init(rawValue: rawValue)
    }

    public var isHead: Bool {
        rawValue == "HEAD" || rawValue == "@"
    }
}
