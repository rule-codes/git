extension Git.Hosting {
    public enum Laws {}
}

extension Git.Hosting.Laws {
    public static func owned(
        _ hosting: Git.Hosting,
        by owner: Git.Hosting.Owner
    ) async throws(Git.Hosting.Failure) -> Bool {
        try await hosting.repositories(of: owner).allSatisfy { $0.owner == owner }
    }

    public static func bounded(
        _ hosting: Git.Hosting,
        in repository: Git.Repository,
        since: Time.Instant?,
        limit: Cardinal
    ) async throws(Git.Hosting.Failure) -> Bool {
        let commits = try await hosting.commits(in: repository, since: since, limit: limit)
        guard Cardinal(UInt(commits.count)) <= limit else { return false }
        return commits.allSatisfy { commit in since.map { commit.time >= $0 } ?? true }
    }
}
