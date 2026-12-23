#if Checkouts
    internal import Git
    internal import Git_Client
    internal import Git_Hosting
    internal import File_System
    internal import Path

    extension Git.Client {
        internal func folder(_ text: Swift.String) throws(Git.Hosting.Failure) -> File.Directory {
            do throws(Path::Path.Error) {
                return try File.Directory(validating: text)
            } catch {
                throw .unknown
            }
        }

        internal func repositories(in owner: Git.Hosting.Owner) throws(Git.Hosting.Failure) -> [Git.Repository] {
            let folder = try folder(owner.name)
            let directories: [File.Directory]
            do throws(File.Directory.Contents.Error) {
                directories = try folder.directories()
            } catch {
                throw .unknown
            }
            return
                directories
                .filter { File.System.Stat.exists(at: $0.path / ".git") }
                .map { Git.Repository(owner: owner, name: $0.name.description) }
                .sorted { $0.name < $1.name }
        }

        internal func commits(
            in repository: Git.Repository,
            since: Time.Instant?,
            limit: Cardinal
        ) throws(Git.Hosting.Failure) -> [Git.Commit] {
            let directory = try folder(owner: repository.owner.name, name: repository.name)
            guard File.System.Stat.exists(at: directory.path / ".git") else { throw .unknown }
            let commits: [Git.Commit]
            do throws(Git.Client.Error) {
                commits = try self.commits(since: since, limit: limit, at: directory.path)
            } catch {
                throw .unavailable
            }
            return
                commits
                .filter { commit in since.map { commit.time >= $0 } ?? true }
                .enumerated()
                .sorted { ($0.element.time, $1.offset) > ($1.element.time, $0.offset) }
                .map(\.element)
        }

        internal func folder(owner: Swift.String, name: Swift.String) throws(Git.Hosting.Failure) -> File.Directory {
            guard !name.isEmpty, name != ".", name != "..", !name.contains("/") else { throw .unknown }
            return try folder(owner + "/" + name)
        }
    }
#endif
