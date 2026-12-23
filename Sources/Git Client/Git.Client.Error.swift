public import Git
public import Process

extension Git.Client {
    @frozen public enum Error: Swift.Error, Equatable {

        case execution(executable: Swift.String, reason: Swift.String)
        case command(
            arguments: [Swift.String],
            termination: Process.Status,
            stdout: [UInt8],
            stderr: [UInt8]
        )
        case advertisement(Git.Ref.Advertisement.Error)
        case status(Git.Status.Error)
        case object(Swift.String)
        case count(Swift.String)
        case time(Swift.String)
        case paths(Swift.String)
        case missing(Git.Ref.Name)
    }
}

extension Git.Client.Error: Swift.Hashable {}
