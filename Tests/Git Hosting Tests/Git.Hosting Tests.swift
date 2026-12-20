import Git_Hosting
import Testing
import Time

@Suite(.timeLimit(.minutes(1)))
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
}
