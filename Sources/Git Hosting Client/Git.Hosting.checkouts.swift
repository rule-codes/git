#if Checkouts
    public import Git
    public import Git_Client
    public import Git_Hosting

    extension Git.Hosting {
        public static func checkouts(client: Git.Client = Git.Client()) -> Self {
            Self(
                repositories: { input throws(Git.Hosting.Failure) in
                    try client.repositories(in: input.owner)
                },
                commits: { input throws(Git.Hosting.Failure) in
                    try client.commits(in: input.repository, since: input.since, limit: input.limit)
                }
            )
        }
    }
#endif
