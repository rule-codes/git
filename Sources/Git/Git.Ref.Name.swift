extension Git.Ref {

    @frozen public struct Name: Sendable, Equatable, Hashable, RawRepresentable {
        public let rawValue: String

        public init(_ rawValue: String) throws(Error) {
            let bytes = Array(rawValue.utf8)
            guard
                rawValue != "@",
                bytes.contains(47),
                bytes.first != 47,
                bytes.last != 47,
                bytes.last != 46,
                !bytes.contains(92),
                !rawValue.contains("//"),
                !rawValue.contains(".."),
                !rawValue.contains("@{")
            else {
                throw .invalid(rawValue)
            }

            for byte in bytes {
                guard
                    byte >= 32,
                    byte != 127,
                    ![32, 126, 94, 58, 63, 42, 91].contains(byte)
                else {
                    throw .invalid(rawValue)
                }
            }

            for component in rawValue.split(separator: "/", omittingEmptySubsequences: false) {
                guard
                    !component.isEmpty,
                    component.first != ".",
                    !component.hasSuffix(".lock")
                else {
                    throw .invalid(rawValue)
                }
            }

            self.rawValue = rawValue
        }

        public init?(rawValue: String) {
            do throws(Error) {
                try self.init(rawValue)
            } catch {
                return nil
            }
        }
    }
}

extension Git.Ref.Name: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Git.Ref.Name {
    public static func branch(_ branch: Git.Branch) throws(Error) -> Self {
        try Self("refs/heads/\(branch)")
    }

    public static func remote(_ remote: String, branch: Git.Branch) throws(Error) -> Self {
        try Self("refs/remotes/\(remote)/\(branch)")
    }
}
