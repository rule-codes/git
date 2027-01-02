import Cardinal
import Git
import Git_Hosting
import Git_Hosting_Test_Support
import Interface
import Source
import Standard_Library_Extensions_Test_Support
import Testing
import Time

@Suite(.hang)
struct `Git.Hosting Tests` {
    @Test
    func `an interface built from closures answers each operation with its input`() async throws {
        let owner = Git.Hosting.Owner(name: "owner")
        let repository = Git.Repository(owner: owner, name: "name")
        let hosting = Git.Hosting(
            repositories: { input throws(Git.Hosting.Failure) in [Git.Repository(owner: input.owner, name: "name")] },
            commits: { input throws(Git.Hosting.Failure) in
                guard input.repository == repository, input.since == nil, input.limit == 3 else { throw .unknown }
                return []
            }
        )
        #expect(try await hosting.repositories(of: owner) == [repository])
        #expect(try await hosting.commits(in: repository, since: nil, limit: 3) == [])
        await #expect(throws: Git.Hosting.Failure.unknown) {
            try await hosting.commits(in: repository, since: nil, limit: 4)
        }
    }

    @Test
    func `an operation that is not implemented fails as unavailable`() {
        let error = Interface.Unimplemented.Error(
            interface: "Git.Hosting",
            operation: "commits",
            location: Source.Location(fileID: "Module/File.swift", filePath: "/Module/File.swift", line: 3, column: 1)
        )
        #expect(Git.Hosting.Failure.unimplemented(error) == .unavailable)
    }

    static let owner = Git.Hosting.Owner(name: "asked")

    static func hosting(listing owner: Git.Hosting.Owner, committed time: Time.Instant) -> Git.Hosting {
        let id = Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))
        let commits = id.map {
            [Git.Commit(id: $0, message: "one", author: .init(name: "An Author", address: "author@example.com"), time: time)]
        }
        return Git.Hosting(
            repositories: { _ throws(Git.Hosting.Failure) in [Git.Repository(owner: owner, name: "one")] },
            commits: { _ throws(Git.Hosting.Failure) in commits ?? [] }
        )
    }

    @Test func `a hosting that keeps to the question keeps both laws`() async throws {
        let time = Time.Instant(secondsSinceUnixEpoch: 100)
        let hosting = Self.hosting(listing: Self.owner, committed: time)
        let repository = Git.Repository(owner: Self.owner, name: "one")
        #expect(try await Git.Hosting.Laws.owned(hosting, by: Self.owner))
        #expect(try await Git.Hosting.Laws.bounded(hosting, in: repository, since: time, limit: 1))
    }

    @Test func `another owner's repository, too many commits and an older commit break them`() async throws {
        let hosting = Self.hosting(listing: .init(name: "other"), committed: .init(secondsSinceUnixEpoch: 100))
        let repository = Git.Repository(owner: Self.owner, name: "one")
        let later = Time.Instant(secondsSinceUnixEpoch: 200)
        #expect(try await !Git.Hosting.Laws.owned(hosting, by: Self.owner))
        #expect(try await !Git.Hosting.Laws.bounded(hosting, in: repository, since: nil, limit: 0))
        #expect(try await !Git.Hosting.Laws.bounded(hosting, in: repository, since: later, limit: 1))
    }
}
