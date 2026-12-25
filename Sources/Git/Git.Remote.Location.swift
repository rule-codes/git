extension Git.Remote {

    @frozen public struct Location: Equatable, Hashable, RawRepresentable {
        public let rawValue: String

        public init(_ rawValue: String) throws(Error) {
            guard let first = rawValue.utf8.first, first != 45, !rawValue.utf8.contains(0) else {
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

extension Git.Remote.Location: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Git.Remote.Location: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        do throws(Error) {
            try self.init(value)
        } catch {
            preconditionFailure("Invalid Git remote location literal: \(value) (\(error))")
        }
    }
}

extension Git.Remote.Location: ExpressibleByStringInterpolation {}
