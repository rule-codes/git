extension Git.Ref {

    @frozen public struct Name: Equatable, Hashable, RawRepresentable {
        public let rawValue: String

        public init(_ rawValue: String) throws(Error) {
            guard rawValue.utf8.contains(47), Self.components(in: rawValue.utf8) else {
                throw .invalid(rawValue)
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

extension Git.Ref.Name {
    internal static func components(in bytes: Swift.String.UTF8View) -> Bool {
        let lock: UInt64 = 0x2E_6C_6F_63_6B
        var suffix: UInt64 = 0
        var previous: UInt8 = 47
        for byte in bytes {
            switch byte {
            case 0...32, 42, 58, 63, 91, 92, 94, 126, 127:
                return false

            case 46:
                guard previous != 46, previous != 47 else { return false }

            case 47:
                guard previous != 47, suffix != lock else { return false }

            case 123:
                guard previous != 64 else { return false }

            default:
                break
            }
            suffix = (suffix << 8 | UInt64(byte)) & 0xFF_FF_FF_FF_FF
            previous = byte
        }
        return previous != 46 && previous != 47 && suffix != lock
    }
}

extension Git.Ref.Name: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Git.Ref.Name {
    public static func branch(_ branch: Git.Branch) throws(Error) -> Self {
        try Self("refs/heads/" + branch.description)
    }

    public static func remote(_ remote: String, branch: Git.Branch) throws(Error) -> Self {
        var name = "refs/remotes/"
        name.reserveCapacity(name.utf8.count + remote.utf8.count + 1 + branch.description.utf8.count)
        name += remote
        name += "/"
        name += branch.description
        return try Self(name)
    }
}
