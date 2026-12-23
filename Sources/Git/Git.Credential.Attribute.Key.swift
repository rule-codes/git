extension Git.Credential.Attribute {
    @frozen public struct Key: Sendable, Equatable, RawRepresentable {
        public let rawValue: Swift.String

        private init(unchecked rawValue: Swift.String) {
            self.rawValue = rawValue
        }

        public init(_ rawValue: Swift.String) throws(Git.Credential.Attributes.Error) {
            guard !rawValue.isEmpty, !rawValue.utf8.contains(where: { $0 == 0 || $0 == 10 || $0 == 13 || $0 == 61 }) else {
                throw .key(rawValue)
            }
            self.init(unchecked: rawValue)
        }

        public init?(rawValue: Swift.String) {
            do throws(Git.Credential.Attributes.Error) {
                try self.init(rawValue)
            } catch {
                return nil
            }
        }
    }
}

extension Git.Credential.Attribute.Key {
    public static let `protocol` = Self(unchecked: "protocol")

    public static let host = Self(unchecked: "host")

    public static let path = Self(unchecked: "path")

    public static let username = Self(unchecked: "username")

    public static let password = Self(unchecked: "password")
}

extension Git.Credential.Attribute.Key: CustomStringConvertible {
    public var description: Swift.String { rawValue }
}

extension Git.Credential.Attribute.Key: Swift.Hashable {}
