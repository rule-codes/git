internal import Environment

extension Git {
    public struct Credential: Sendable, Equatable {
        public let name: Swift.String

        internal let password: Swift.String

        public init(name: Swift.String, password: Swift.String) {
            self.name = name
            self.password = password
        }
    }
}

extension Git.Credential: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: Swift.String { "\(name):(hidden)" }

    public var debugDescription: Swift.String { description }

    public var customMirror: Mirror { Mirror(self, children: ["name": name]) }
}

extension Git.Credential {
    static let variables = (name: "GIT_CLIENT_CREDENTIAL_NAME", password: "GIT_CLIENT_CREDENTIAL_PASSWORD")

    static let configuration = [
        "-c", "credential.helper=",
        "-c", #"credential.helper=!f() { test "$1" = get && printf 'username=%s\npassword=%s\n' "$\#(variables.name)" "$\#(variables.password)"; }; f"#,
    ]

    func environment(over snapshot: Environment.Snapshot) -> Environment.Snapshot {
        var environment = snapshot
        for name in snapshot.values.keys where name.hasPrefix("GIT_TRACE") || name == "GIT_CURL_VERBOSE" {
            environment[name] = nil
        }
        environment["GIT_TERMINAL_PROMPT"] = "0"
        environment[Self.variables.name] = name
        environment[Self.variables.password] = password
        return environment
    }

    func redacted(_ bytes: [UInt8]) -> [UInt8] {
        let secret = Array(password.utf8)
        guard !secret.isEmpty else { return bytes }
        var kept: [UInt8] = []
        var rest = bytes[0...]
        while let found = rest.firstRange(of: secret) {
            kept += rest[..<found.lowerBound]
            kept += Array("(hidden)".utf8)
            rest = rest[found.upperBound...]
        }
        return kept + rest
    }
}

extension Git.Credential: Swift.Hashable {}
