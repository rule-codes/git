extension Git {

    @frozen public struct Path: Sendable, Equatable, Hashable, RawRepresentable {
        public let rawValue: String

        public init(_ rawValue: String) throws(Error) {
            guard !rawValue.isEmpty, !rawValue.utf8.contains(0) else {
                throw .invalid(rawValue)
            }
            for component in rawValue.split(separator: "/", omittingEmptySubsequences: false) {
                guard !component.isEmpty, component != ".", component != ".." else {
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

extension Git.Path: Comparable {
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

extension Git.Path: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Git.Path {
    public var components: [Substring] {
        rawValue.split(separator: "/", omittingEmptySubsequences: false)
    }

    public func appending(_ other: Self) -> Self {
        Self(unchecked: rawValue + "/" + other.rawValue)
    }

    public func isWithin(_ other: Self) -> Bool {
        rawValue == other.rawValue || rawValue.hasPrefix(other.rawValue + "/")
    }

    @usableFromInline
    internal init(unchecked rawValue: String) {
        self.rawValue = rawValue
    }
}

extension Git.Path: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        do throws(Error) {
            try self.init(value)
        } catch {
            preconditionFailure("Invalid Git path literal: \(value) (\(error))")
        }
    }
}

extension Git.Path: ExpressibleByStringInterpolation {}
