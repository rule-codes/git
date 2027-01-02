public import Git

extension Git {
    @frozen public struct Repository: Equatable, Hashable {
        public let owner: Git.Hosting.Owner
        public let name: Swift.String

        public init(owner: Git.Hosting.Owner, name: Swift.String) {
            self.owner = owner
            self.name = name
        }
    }
}

extension Git.Repository {
    public init?(_ text: some Swift.StringProtocol) {
        guard let slash = text.utf8.firstIndex(of: UInt8(ascii: "/")) else { return nil }
        let owner = text[..<slash]
        let name = text[text.utf8.index(after: slash)...]
        guard !owner.isEmpty, !name.isEmpty, !name.utf8.contains(UInt8(ascii: "/")) else { return nil }
        self.init(owner: Git.Hosting.Owner(name: Swift.String(owner)), name: Swift.String(name))
    }
}

extension Git.Repository: Swift.CustomStringConvertible {
    public var description: Swift.String { "\(owner.name)/\(name)" }
}

extension Git.Repository: RawRepresentable {
    public init?(rawValue: Swift.String) { self.init(rawValue) }

    public var rawValue: Swift.String { description }
}
