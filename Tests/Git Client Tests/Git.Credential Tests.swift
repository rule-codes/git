import Environment
import Foundation
import Git
import Path
import Process
import Testing

@testable import Git_Client

@Suite
struct `Git.Credential Tests` {
    let credential = Git.Credential(name: "x-access-token", password: "invented-password")

    @Test
    func `git's process does not trace, and asks no person`() {
        let environment = credential.environment(over: .init(["GIT_TRACE_CURL": "1", "GIT_CURL_VERBOSE": "1", "HOME": "/h"]))
        #expect(environment["GIT_TRACE_CURL"] == nil)
        #expect(environment["GIT_CURL_VERBOSE"] == nil)
        #expect(environment["HOME"] == "/h")
        #expect(environment["GIT_TERMINAL_PROMPT"] == "0")
    }

    @Test
    func `every place of the password is hidden, and an empty password hides nothing`() {
        let said = Array("invented-password, a invented-password b invented-passwor".utf8)
        #expect(Swift.String(decoding: credential.redacted(said), as: UTF8.self) == "(hidden), a (hidden) b invented-passwor")
        #expect(credential.redacted([]) == [])
        #expect(Git.Credential(name: "a", password: "").redacted(said) == said)
    }

    @Test
    func `a command with a credential gives what git wrote`() throws {
        let root = try Git.Fixture.makeRoot()
        defer { Git.Fixture.remove(root) }
        let said = try Git.Client().bytes(["--version"], credential: credential, at: root)
        #expect(said.starts(with: "git version ".utf8))
    }

    #if !os(Windows)
        @Test
        func `git takes the credential from its helper, and no argument holds the password`() throws {
            #expect(!Git.Credential.configuration.joined().contains("invented-password"))
            let script = #"printf 'protocol=https\nhost=example.invalid\n\n' | "$0" "$@" credential fill"#
            let output = try Process.Spawn.run(
                .init(
                    executable: "/bin/sh",
                    arguments: ["-c", script, Git.Client.installed] + Git.Credential.configuration,
                    environment: credential.environment(over: .current()).values,
                    stdout: .pipe,
                    stderr: .pipe
                )
            )
            let said = Swift.String(decoding: output.stdout ?? [], as: UTF8.self)
            #expect(said.contains("username=x-access-token\n"))
            #expect(said.contains("password=invented-password\n"))
            let answer = try Git.Credential.Attributes(parsing: said)
            #expect(answer[.host] == "example.invalid")
            #expect(answer[.username] == "x-access-token")
            #expect(answer[.password] == "invented-password")
        }

        @Test
        func `a push with a credential arrives, and the error of a refused one does not hold the password`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }
            let source = try Git.Fixture.path(root, "source")
            let remote = try Git.Fixture.path(root, "remote.git")
            let client = Git.Client()
            try client.initialize(at: source, worktree: .created)
            try client.initialize(at: remote, worktree: .omitted)
            try client.configure("user.email", "someone@example.com", at: source)
            try client.configure("user.name", "Someone", at: source)
            try Git.Fixture.write("first\n", to: try Git.Fixture.path(source, "Fixture.txt"))
            try client.add(at: source)
            let first = try client.commit(message: "first", at: source)
            let main = try Git.Ref.Name("refs/heads/main")
            try client.push(first, to: remote.string, as: main, credential: credential, at: source)
            #expect(try client.probe(remote.string, ref: main).object == first)

            let hook = remote.string + "/hooks/pre-receive"
            try client.configure("core.hooksPath", remote.string + "/hooks", at: remote)
            try "#!/bin/sh\necho \"said $GIT_CLIENT_CREDENTIAL_PASSWORD\"\nexit 1\n".write(toFile: hook, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: hook)
            try Git.Fixture.write("second\n", to: try Git.Fixture.path(source, "Fixture.txt"))
            try client.add(at: source)
            let second = try client.commit(message: "second", at: source)
            do throws(Git.Client.Error) {
                try client.push(second, to: remote.string, as: main, credential: credential, at: source)
                Issue.record("the hook refuses the push")
            } catch {
                guard case .command(let arguments, _, let stdout, let stderr) = error else { throw error }
                let said = Swift.String(decoding: stdout + stderr, as: UTF8.self)
                #expect(said.contains("said (hidden)"))
                #expect(!(said + arguments.joined()).contains("invented-password"))
            }
            #expect(try client.probe(remote.string, ref: main).object == first)
        }
    #endif
}
