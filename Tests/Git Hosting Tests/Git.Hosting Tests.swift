import Git
import Git_Hosting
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
}
