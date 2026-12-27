extension Git {

    @frozen public struct Path: Equatable, Hashable, RawRepresentable {
        public let rawValue: String

        public init(_ rawValue: String) throws(Error) {
            var component = Component.empty
            for byte in rawValue.utf8 {
                switch byte {
                case 0:
                    throw .invalid(rawValue)

                case 47:
                    guard component == .name else {
                        throw .invalid(rawValue)
                    }
                    component = .empty

                case 46:
                    component =
                        switch component {
                        case .empty: .dot
                        case .dot: .dots
                        case .dots, .name: .name
                        }

                default:
                    component = .name
                }
            }
            guard component == .name else {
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
