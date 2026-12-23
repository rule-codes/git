public import Cardinal
public import Git
public import Interface
public import Time

extension Git {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Hosting: Hosting.Interface, Sendable {
        public protocol Interface {
            func repositories(of owner: Git.Hosting.Owner) async throws(Git.Hosting.Failure) -> [Git.Repository]
            func commits(in repository: Git.Repository, since: Time.Instant?, limit: Cardinal) async throws(Git.Hosting.Failure) -> [Git.Commit]
        }
    }
}
