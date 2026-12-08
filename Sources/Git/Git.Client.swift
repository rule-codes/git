public import Cardinal
public import Path
private import Process

extension Git {

    public struct Client: Sendable {
        public let executable: Swift.String

        public init(executable: Swift.String = Git.Client.installed) {
            self.executable = executable
        }
    }
}

extension Git.Client {
    private func execute(
        _ arguments: [Swift.String],
        at directory: Path::Path? = nil
    ) throws(Error) -> Process.Output {
        do throws(Process.Error) {
            return try Process.Spawn.run(
                .init(
                    executable: executable,
                    arguments: arguments,
                    stdout: .pipe,
                    stderr: .pipe,
                    directory: directory
                )
            )
        } catch {
            throw .execution(executable: executable, reason: "\(error)")
        }
    }

    internal func bytes(
        _ arguments: [Swift.String],
        at directory: Path::Path? = nil
    ) throws(Error) -> [UInt8] {
        let output = try execute(arguments, at: directory)
        guard output.status == .exited(code: 0) else {
            throw .command(
                arguments: arguments,
                termination: termination(output.status),
                stdout: output.stdout ?? [],
                stderr: output.stderr ?? []
            )
        }
        return output.stdout ?? []
    }

    private func termination(_ status: Process.Status) -> Termination {
        switch status {
        case .exited(let code):
            return .exited(code: code)

        case .signaled(let signal):
            return .signaled(signal: signal)

        case .stopped(let signal):
            return .stopped(signal: signal)
        }
    }

    internal func result(
        _ arguments: [Swift.String],
        at directory: Path::Path? = nil
    ) throws(Error) -> (termination: Termination, stdout: [UInt8], stderr: [UInt8]) {
        let output = try execute(arguments, at: directory)
        return (
            termination: termination(output.status),
            stdout: output.stdout ?? [],
            stderr: output.stderr ?? []
        )
    }

    internal func text(
        _ arguments: [Swift.String],
        at directory: Path::Path? = nil
    ) throws(Error) -> Swift.String {
        let bytes = try bytes(arguments, at: directory)
        var start = bytes.startIndex
        var end = bytes.endIndex
        while start < end, [9, 10, 13, 32].contains(bytes[start]) {
            start = bytes.index(after: start)
        }
        while start < end, [9, 10, 13, 32].contains(bytes[bytes.index(before: end)]) {
            end = bytes.index(before: end)
        }
        return Swift.String(decoding: bytes[start..<end], as: UTF8.self)
    }
}

extension Git.Client {
    public func paths(at directory: Path::Path) throws(Error) -> [Swift.String] {
        let output = try bytes(
            ["ls-files", "-z", "--cached", "--others", "--exclude-standard"],
            at: directory
        )
        var paths: [Swift.String] = []
        var start = output.startIndex
        while start < output.endIndex {
            guard let end = output[start...].firstIndex(of: 0) else {
                throw .paths("unterminated Git path record")
            }
            let bytes = output[start..<end]
            guard let path = Swift.String(validating: bytes, as: Swift.UTF8.self), !path.isEmpty
            else {
                throw .paths("invalid Git path")
            }
            paths.append(path)
            start = output.index(after: end)
        }
        guard Set(paths).count == paths.count else { throw .paths("duplicate Git path") }
        return paths.sorted()
    }
}

extension Git.Client {

    /// The `git` executable found on `PATH`, or the conventional path when
    /// none is found.
    public static var installed: Swift.String {
        do throws(Process.Error) {
            return try Process.Spawn.Executable.resolve(executableName)
        } catch {
            return conventionalPath
        }
    }

    static let executableName = "git"

    #if os(Windows)
        static let conventionalPath = #"C:\Program Files\Git\cmd\git.exe"#
    #else
        static let conventionalPath = "/usr/bin/git"
    #endif
}

extension Git.Client {
    public func initialize(at directory: Path::Path, worktree: Worktree) throws(Error) {
        var arguments = ["init"]
        if worktree == .omitted {
            arguments.append("--bare")
        }
        arguments.append(directory.string)
        _ = try bytes(arguments)
    }

    public func fetch(
        _ remote: Swift.String,
        ref: Git.Ref.Name,
        into destination: Git.Ref.Name? = nil,
        at directory: Path::Path
    ) throws(Error) {
        let specification = destination.map { "\(ref):\($0)" } ?? ref.description
        _ = try bytes(["fetch", "--no-tags", remote, specification], at: directory)
    }

    /// Fetches the commit `object` from `remote` into the ref `destination`. A `depth` fetches that many
    /// commits of its history (`--depth`); like a clone's, it holds only for a transport remote.
    public func fetch(
        _ remote: Swift.String,
        object: Git.Object.ID,
        into destination: Git.Ref.Name,
        depth: Cardinal? = nil,
        at directory: Path::Path
    ) throws(Error) {
        var arguments = ["fetch", "--no-tags"]
        if let depth {
            arguments += ["--depth", "\(depth)"]
        }
        arguments += [remote, "\(object):\(destination)"]
        _ = try bytes(arguments, at: directory)
    }

    public func merge(
        _ reference: Swift.String,
        mode: Git.Merge.Mode,
        at directory: Path::Path
    ) throws(Error) {
        var arguments = ["merge"]
        if mode == .fast {
            arguments.append("--ff-only")
        }
        arguments.append(reference)
        _ = try bytes(arguments, at: directory)
    }

    /// Clones `remote` into `directory`.
    ///
    /// A `depth` truncates history to that many commits of the cloned
    /// branch (`--depth`, which implies `--single-branch`). Git honours it
    /// only for a transport remote: a plain local path ignores it, so a
    /// local shallow clone spells its remote `file://<path>`.
    public func clone(
        _ remote: Swift.String,
        branch: Swift.String? = nil,
        depth: Cardinal? = nil,
        worktree: Worktree = .created,
        checkout: Checkout = .performed,
        to directory: Path::Path
    ) throws(Error) {
        var arguments = ["clone", "--origin", "origin", "--no-tags"]
        if let branch {
            arguments += ["--single-branch", "--branch", branch]
        }
        if let depth {
            arguments += ["--depth", "\(depth)"]
        }
        if worktree == .omitted {
            arguments.append("--bare")
        }
        if checkout == .skipped {
            arguments.append("--no-checkout")
        }
        arguments += [remote, directory.string]
        _ = try bytes(arguments)
    }

    public func checkout(
        detached object: Git.Object.ID,
        at directory: Path::Path
    ) throws(Error) {
        _ = try bytes(["checkout", "--detach", object.description], at: directory)
    }

    /// Points the branch `name` at `object`, made when it is not there and moved when it is (`git branch --force`).
    /// The branch checked out cannot be moved.
    public func branch(_ name: Swift.String, at object: Git.Object.ID, in directory: Path::Path) throws(Error) {
        _ = try bytes(["branch", "--force", name, object.description], at: directory)
    }

    public func `switch`(_ branch: Swift.String, at directory: Path::Path) throws(Error) {
        _ = try bytes(["switch", branch], at: directory)
    }

    public func track(
        _ branch: Swift.String,
        upstream: Swift.String,
        at directory: Path::Path
    ) throws(Error) {
        _ = try bytes(["branch", "--set-upstream-to=\(upstream)", branch], at: directory)
    }

    /// Stages exactly `paths` (relative to `directory`) for the next commit.
    public func add(_ paths: [Swift.String], at directory: Path::Path) throws(Error) {
        _ = try bytes(["add", "--"] + paths, at: directory)
    }

    /// Stages every change of the worktree: changed, new and removed files (`git add --all`).
    public func add(at directory: Path::Path) throws(Error) {
        _ = try bytes(["add", "--all"], at: directory)
    }

    /// The staged changes as one patch that `git apply` takes back, binary files included; empty when nothing
    /// is staged.
    public func patch(at directory: Path::Path) throws(Error) -> [UInt8] {
        try bytes(["diff", "--cached", "--binary"], at: directory)
    }

    /// The paths the staged changes touch, relative to the top of the worktree.
    public func staged(at directory: Path::Path) throws(Error) -> [Swift.String] {
        let output = try bytes(["diff", "--cached", "--name-only", "-z"], at: directory)
        return output.split(separator: 0).map { Swift.String(decoding: $0, as: UTF8.self) }
    }

    /// Adds the remote `name` with the fetch URL `url`.
    public func remote(_ name: Swift.String, url: Swift.String, at directory: Path::Path) throws(Error) {
        _ = try bytes(["remote", "add", name, url], at: directory)
    }

    /// Records the staged changes as one commit with `message` under the
    /// configured identity, and returns the new `HEAD`.
    ///
    /// Only what is staged is committed; nothing is staged implicitly.
    public func commit(
        message: Swift.String,
        at directory: Path::Path
    ) throws(Error)
        -> Git.Object.ID
    {
        _ = try bytes(["commit", "--quiet", "--message", message], at: directory)
        return try head(at: directory)
    }
}

extension Git.Client {

    public func probe(
        _ remote: Swift.String,
        ref: Git.Ref.Name
    ) throws(Error) -> Git.Ref.Advertisement {
        let arguments = ["ls-remote", "--refs", "--exit-code", remote, ref.description]
        let result = try result(arguments)
        switch result.termination {
        case .exited(code: 0):
            break

        case .exited(code: 2):
            throw .missing(ref)

        default:
            throw .command(
                arguments: arguments,
                termination: result.termination,
                stdout: result.stdout,
                stderr: result.stderr
            )
        }
        let output = result.stdout
        let records: [Git.Ref.Advertisement]
        do throws(Git.Ref.Advertisement.Error) {
            records = try Git.Ref.Advertisement.parse(output)
        } catch {
            throw .advertisement(error)
        }
        guard let record = records.first(where: { $0.name == ref }) else {
            throw .missing(ref)
        }
        return record
    }
}

extension Git.Client {
    public func repository(at directory: Path::Path) throws(Error) -> Swift.Bool {
        do throws(Error) {
            return try text(["rev-parse", "--is-inside-work-tree"], at: directory) == "true"
        } catch {
            if case .command = error {
                return false
            }
            throw error
        }
    }

    public func top(at directory: Path::Path) throws(Error) -> Swift.String {
        try text(["rev-parse", "--show-toplevel"], at: directory)
    }

    public func remote(
        _ name: Swift.String,
        at directory: Path::Path
    ) throws(Error) -> Swift.String {
        try text(["remote", "get-url", name], at: directory)
    }

    public func branch(at directory: Path::Path) throws(Error) -> Swift.String {
        try text(["branch", "--show-current"], at: directory)
    }

    public func upstream(
        _ branch: Swift.String,
        at directory: Path::Path
    ) throws(Error) -> Swift.String {
        try text(
            ["for-each-ref", "--format=%(upstream:short)", "refs/heads/\(branch)"],
            at: directory
        )
    }

    public func head(
        _ reference: Swift.String = "HEAD",
        at directory: Path::Path
    ) throws(Error) -> Git.Object.ID {
        let value = try text(["rev-parse", reference], at: directory)
        guard let object = Git.Object.ID(rawValue: value) else {
            throw .object(value)
        }
        return object
    }

    public func contains(
        commit object: Git.Object.ID,
        at directory: Path::Path
    ) throws(Error) -> Swift.Bool {
        let arguments = ["cat-file", "-e", "\(object)^{commit}"]
        let result = try result(arguments, at: directory)
        switch result.termination {
        case .exited(code: 0):
            return true

        case .exited(code: 1), .exited(code: 128):
            return false

        default:
            throw .command(
                arguments: arguments,
                termination: result.termination,
                stdout: result.stdout,
                stderr: result.stderr
            )
        }
    }

    public func tree(
        of object: Git.Object.ID,
        at directory: Path::Path
    ) throws(Error) -> Git.Object.ID {
        let value = try text(["rev-parse", "\(object)^{tree}"], at: directory)
        guard let tree = Git.Object.ID(rawValue: value) else {
            throw .object(value)
        }
        return tree
    }

    /// The number of commits in `range`, as `git rev-list --count` gives it.
    public func count(of range: Swift.String, at directory: Path::Path) throws(Error) -> Cardinal {
        let value = try text(["rev-list", "--count", range], at: directory)
        guard let count = Swift.UInt(value) else {
            throw .count(value)
        }
        return Cardinal(count)
    }

    public func ancestor(
        _ ancestor: Git.Object.ID,
        of descendant: Git.Object.ID,
        at directory: Path::Path
    ) throws(Error) -> Swift.Bool {
        let arguments = ["merge-base", "--is-ancestor", ancestor.description, descendant.description]
        let result = try result(arguments, at: directory)
        switch result.termination {
        case .exited(code: 0):
            return true

        case .exited(code: 1):
            return false

        default:
            throw .command(
                arguments: arguments,
                termination: result.termination,
                stdout: result.stdout,
                stderr: result.stderr
            )
        }
    }

    public func status(at directory: Path::Path) throws(Error) -> [Git.Status.Entry] {
        let output = try bytes(
            ["status", "--porcelain=v1", "-z", "--untracked-files=normal"],
            at: directory
        )
        do throws(Git.Status.Error) {
            return try Git.Status.parse(output)
        } catch {
            throw .status(error)
        }
    }
}

extension Git.Client {
    @available(*, deprecated, message: "rewrite: initialize(at: $0, worktree: $1 ? .omitted : .created)")
    public func initialize(at directory: Path::Path, bare: Swift.Bool) throws(Error) {
        try initialize(at: directory, worktree: bare ? .omitted : .created)
    }

    @available(
        *,
        deprecated,
        message: "rewrite: clone($0, branch: $1, depth: Cardinal($2), worktree: $3 ? .omitted : .created, checkout: $4 ? .performed : .skipped, to: $5)"
    )
    public func clone(
        _ remote: Swift.String,
        branch: Swift.String? = nil,
        depth: Swift.Int?,
        bare: Swift.Bool = false,
        checkout: Swift.Bool = true,
        to directory: Path::Path
    ) throws(Error) {
        try clone(
            remote,
            branch: branch,
            depth: depth.map { Cardinal(Swift.UInt(clamping: $0)) },
            worktree: bare ? .omitted : .created,
            checkout: checkout ? .performed : .skipped,
            to: directory
        )
    }

    @available(
        *,
        deprecated,
        message: "rewrite: clone($0, branch: $1, worktree: $2 ? .omitted : .created, checkout: $3 ? .performed : .skipped, to: $4)"
    )
    public func clone(
        _ remote: Swift.String,
        branch: Swift.String? = nil,
        bare: Swift.Bool,
        checkout: Swift.Bool = true,
        to directory: Path::Path
    ) throws(Error) {
        try clone(
            remote,
            branch: branch,
            worktree: bare ? .omitted : .created,
            checkout: checkout ? .performed : .skipped,
            to: directory
        )
    }

    @available(
        *,
        deprecated,
        message: "rewrite: clone($0, branch: $1, checkout: $2 ? .performed : .skipped, to: $3)"
    )
    public func clone(
        _ remote: Swift.String,
        branch: Swift.String? = nil,
        checkout: Swift.Bool,
        to directory: Path::Path
    ) throws(Error) {
        try clone(
            remote,
            branch: branch,
            checkout: checkout ? .performed : .skipped,
            to: directory
        )
    }

    @available(*, deprecated, renamed: "count(of:at:)")
    public func count(_ range: Swift.String, at directory: Path::Path) throws(Error) -> Swift.Int {
        Swift.Int(clamping: try count(of: range, at: directory))
    }
}
