public import Git
public import Interface

extension Git.Hosting {
    public enum Failure: Swift.String, Swift.Error, Swift.Hashable {
        case unknown
        case unavailable
    }
}

extension Git.Hosting.Failure: Interface.Unimplemented.Carrier {
    public static func unimplemented(_ error: Interface.Unimplemented.Error) -> Self { .unavailable }
}
