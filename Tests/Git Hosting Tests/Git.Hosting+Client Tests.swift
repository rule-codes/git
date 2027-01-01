#if Checkouts
    import Foundation
    import Git
    import Git_Client
    import Git_Hosting
    import Git_Hosting_Client
    import Path
    import Standard_Library_Extensions_Test_Support
    import Testing
    import Time

    @Suite(.hang)
    struct `Git.Hosting+Client Tests` {
        struct Failure: Swift.Error {
            let description: Swift.String
        }

        static func folder() throws -> Path::Path {
            let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            return try Path::Path(validating: url.path)
        }

        static func directory(_ base: Path::Path, _ name: Swift.String) throws -> Path::Path {
            let url = URL(fileURLWithPath: base.string).appending(path: name)
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            return try Path::Path(validating: url.path)
        }

        static func commit(_ message: Swift.String, at directory: Path::Path, client: Git.Client) throws -> Git.Object.ID {
            try message.write(toFile: directory.string + "/File.txt", atomically: true, encoding: .utf8)
            try client.add(at: directory)
            return try client.commit(message: message, at: directory)
        }

        static func checkout(_ base: Path::Path, _ name: Swift.String, commits: [Swift.String], client: Git.Client) throws -> [Git.Object.ID] {
            let directory = try directory(base, name)
            try client.initialize(at: directory, worktree: .created)
            try client.configure("user.email", "author@example.com", at: directory)
            try client.configure("user.name", "An Author", at: directory)
            return try commits.map { message in try commit(message, at: directory, client: client) }
        }

        @Test
        func `the checkouts of a folder are its repositories, by name, and their commits come newest first and bounded`() async throws {
            let root = try Self.folder()
            defer { try? FileManager.default.removeItem(atPath: root.string) }
            let client = Git.Client()
            let ids = try Self.checkout(root, "beta", commits: ["one", "two", "three"], client: client)
            _ = try Self.checkout(root, "alpha", commits: ["only"], client: client)
            _ = try Self.directory(root, "notes")
            try "plain".write(toFile: root.string + "/Plain.txt", atomically: true, encoding: .utf8)

            let hosting = Git.Hosting.checkouts(client: client)
            let owner = Git.Hosting.Owner(name: root.string)
            let repositories = try await hosting.repositories(of: owner)
            #expect(repositories == [Git.Repository(owner: owner, name: "alpha"), Git.Repository(owner: owner, name: "beta")])

            let beta = Git.Repository(owner: owner, name: "beta")
            let all = try await hosting.commits(in: beta, since: nil, limit: 10)
            #expect(all.map(\.id) == ids.reversed())
            #expect(all.allSatisfy { $0.author == Git.Commit.Author(name: "An Author", address: "author@example.com") })
            #expect(try await hosting.commits(in: beta, since: nil, limit: 2).map(\.id) == Swift.Array(ids.reversed().prefix(2)))

            let oldest = try #require(all.map(\.time).min())
            #expect(try await hosting.commits(in: beta, since: oldest, limit: 10).map(\.id) == ids.reversed())
            let later = Time.Instant(secondsSinceUnixEpoch: oldest.seconds + 3_600)
            #expect(try await hosting.commits(in: beta, since: later, limit: 10) == [])
        }

        @Test
        func `an owner or a repository that is not there is unknown`() async throws {
            let root = try Self.folder()
            defer { try? FileManager.default.removeItem(atPath: root.string) }
            _ = try Self.directory(root, "notes")
            let hosting = Git.Hosting.checkouts()
            let owner = Git.Hosting.Owner(name: root.string)

            await #expect(throws: Git.Hosting.Failure.unknown) {
                try await hosting.repositories(of: Git.Hosting.Owner(name: root.string + "/missing"))
            }
            await #expect(throws: Git.Hosting.Failure.unknown) {
                try await hosting.repositories(of: Git.Hosting.Owner(name: ""))
            }
            for name in ["notes", "missing", "..", "a/b", ""] {
                await #expect(throws: Git.Hosting.Failure.unknown) {
                    try await hosting.commits(in: Git.Repository(owner: owner, name: name), since: nil, limit: 1)
                }
            }
        }

        @Test
        func `the commits of a checkout without a commit are unavailable`() async throws {
            let root = try Self.folder()
            defer { try? FileManager.default.removeItem(atPath: root.string) }
            _ = try Self.checkout(root, "empty", commits: [], client: Git.Client())
            let hosting = Git.Hosting.checkouts()
            await #expect(throws: Git.Hosting.Failure.unavailable) {
                try await hosting.commits(in: Git.Repository(owner: Git.Hosting.Owner(name: root.string), name: "empty"), since: nil, limit: 1)
            }
        }
    }
#endif
