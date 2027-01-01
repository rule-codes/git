extension Git.Object {

    @frozen public struct ID: Equatable, Hashable, RawRepresentable {
        public let rawValue: String

        public init(_ rawValue: String) throws(Error) {
            let bytes = rawValue.utf8
            guard
                bytes.count == 40 || bytes.count == 64,
                bytes.allSatisfy({
                    (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0)
                })
            else {
                throw .invalid(rawValue)
            }
            self.rawValue = rawValue
        }

        package init(digits: String) {
            rawValue = digits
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

extension Git.Object.ID: CustomStringConvertible {
    public var description: String { rawValue }
}
