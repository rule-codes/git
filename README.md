# git

Use this package when a Swift tool needs to drive the installed `git` on a local repository: clone, fetch, commit, check out, and read back state such as the current commit, ancestry, status and file list as typed values. Start from `Git.Client`. To parse Git's own output formats without running `git`, start from `Git.Status.parse(_:)` or `Git.Ref.Advertisement.parse(_:)`, and use `Git.Ref.Name` and `Git.Object.ID` to validate names and object IDs on their own. To list the repositories of an owner and their commits from any host of repositories, start from `Git.Hosting`. For the GitHub API, use github.

## Interface

`Git.Hosting` is an `@Interface` with two operations, and both fail with `Git.Hosting.Failure`:

- `repositories(of owner: Git.Hosting.Owner) -> [Git.Repository]`: the repositories of an owner.
- `commits(in repository: Git.Repository, since: Time.Instant?, limit: Cardinal) -> [Git.Commit]`: the commits of a repository, newest first, from a moment on and bounded.

`Git.Hosting`, `Git.Repository`, `Git.Hosting.Owner`, `Git.Commit` and `Git.Object.ID` are in the product `Git Hosting`, which does not run git and takes neither process nor path, so a server can take them alone. `Git` re-exports `Git Hosting`. The product `Git Hosting Client`, behind the trait `Checkouts`, answers `Git.Hosting` over `Git.Client` for the checkouts in one folder.

## Laws

- `Git.Client` runs `git` as a subprocess for every call, with no timeout. By default it uses the `git` that `Process.Spawn.Executable.resolve(_:)` finds on `PATH` when the client is created: a regular file with an execute bit, or on Windows a file with an executable extension. When none is found, it falls back to `/usr/bin/git`, or the standard Git for Windows path.
- A non-zero exit fails with the arguments, the termination and both output streams, with these exceptions. `Git.Client.repository(at:)` returns false for any failing `git` command. `Git.Client.contains(commit:at:)` returns false for exit codes 1 and 128. `Git.Client.ancestor(_:of:at:)` returns false for exit code 1.
- Text results are trimmed of surrounding spaces, tabs and line breaks. `Git.Client.branch(at:)` returns an empty string on a detached HEAD, and `Git.Client.upstream(_:at:)` returns an empty string for a branch with no upstream.
- Fetches and clones never fetch tags. A clone names its remote `origin`, and a clone of one branch fetches only that branch.
- `Git.Client.Worktree.omitted` makes a bare repository. `Git.Client.Checkout.skipped` clones without checking out the branch.
- A clone with `depth` truncates history only when the remote is a transport URL. Git ignores `depth` for a plain local path, so a shallow local clone needs a `file://` remote.
- `Git.Merge.Mode.fast` allows only a fast-forward. `Git.Merge.Mode.any` lets Git create a merge commit.
- `Git.Client.commit(message:at:)` records only what is already staged, under the identity Git is configured with, and returns the new HEAD.
- `Git.Client.probe(_:ref:)` asks the remote for the ref with `--exit-code`. A remote with no matching ref fails as a command with exit code 2. The missing-ref error appears only when the remote matched other refs ending in the same name but not the exact one.
- `Git.Client.status(at:)` reports an untracked directory as one entry rather than listing its files.
- `Git.Client.paths(at:)` lists tracked files and untracked files that aren't ignored, sorted. A path that isn't valid UTF-8, or one listed twice, fails.
- `Git.Status.parse(_:)` reads the NUL-separated porcelain v1 status that git status prints with -z. Each entry is two status letters, a space and a NUL-terminated path. When either letter is renamed or copied, a second NUL-terminated path follows and becomes the entry's `origin`.
- Status paths stay raw bytes. They are not decoded, so names with spaces or in any encoding come through unchanged.
- `Git.Ref.Advertisement.parse(_:)` reads one object ID, a tab and a reference name per line, with lines separated by LF. Empty lines are skipped. A line without exactly one tab is refused.
- Every parse error carries the byte offset where the problem starts.
- `Git.Client.count(of:at:)` is the commit count that `git rev-list --count` prints, as a `Cardinal`.
- `Git.Object.ID` is 40 or 64 hexadecimal digits, so both SHA-1 and SHA-256 IDs are accepted. Upper and lower case are both accepted and kept as given.
- `Git.Ref.Name` follows the rules of `git check-ref-format` and also needs at least one slash, so a short name such as `main` is refused while `refs/heads/main` is accepted. Non-ASCII names are accepted.
- The `description` of a `Git.Ref.Name` or a `Git.Object.ID` is its text as Git writes it, so either one can be interpolated into a Git argument.
- A peeled tag line from a remote, whose name ends in `^{}`, parses as a record under the tag's name with `isPeeled` set; its object is what the annotated tag points to.
- Every answer of `Git.Hosting` keeps these laws. `repositories(of:)` gives each repository of the owner once, each with that owner. `commits(in:since:limit:)` gives at most `limit` commits, newest first by `Git.Commit.time`, each at or after `since`, or the newest when `since` is none. An owner or a repository the host does not know fails with `unknown`; a host that cannot answer fails with `unavailable`.
- `Git.Hosting.checkouts(client:)` reads the owner's name as the path of a folder. Its repositories are the folders in it that hold a `.git` entry, sorted by name; other entries are left out. A repository's commits are those of `git log` from its HEAD. A missing folder, or a repository name that is empty, `.`, `..` or holds a slash, is `unknown`.
- `Git.Client.commits(since:limit:at:)` is `git log` with `--max-count` and `--since`: it selects by commit time, at or after `since`, newest commit first. `Git.Commit.time` is the author time, so `Git.Hosting.checkouts(client:)` keeps only the commits whose author time is at or after `since` and orders them by it.
