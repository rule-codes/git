extension Git {

    @frozen public struct Branch: Sendable, Equatable, Hashable, RawRepresentable {
        public let rawValue: String

        public init(_ rawValue: String) throws(Error) {
            do throws(Git.Ref.Name.Error) {
                _ = try Git.Ref.Name("refs/heads/\(rawValue)")
            } catch {
                throw .invalid(rawValue)
            }
            guard !rawValue.hasPrefix("-") else {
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

extension Git.Branch: Comparable {
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

extension Git.Branch: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Git.Branch: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        do throws(Error) {
            try self.init(value)
        } catch {
            preconditionFailure("Invalid Git branch literal: \(value) (\(error))")
        }
    }
}

extension Git.Branch: ExpressibleByStringInterpolation {}
