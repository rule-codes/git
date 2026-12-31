public import Cardinal
internal import Environment
public import Git
public import Path
internal import Process
public import Time

extension Git {

    @frozen public struct Client {
        public let executable: Swift.String

        public init(executable: Swift.String = Git.Client.installed) {
            self.executable = executable
        }
    }
}

extension Git.Client {
    internal func result(
        _ arguments: [Swift.String],
        environment: [Swift.String: Swift.String]? = nil,
        at directory: Path::Path? = nil,
        input: [UInt8]? = nil,
        timeout: Swift.Duration? = nil
    ) throws(Error) -> (termination: Process.Status, stdout: [UInt8], stderr: [UInt8]) {
        let output: Process.Output
        do throws(Process.Error) {
            output = try Process.Spawn.run(
                .init(
                    executable: executable,
                    arguments: arguments,
                    environment: environment,
                    stdin: input.map { .bytes($0) } ?? .inherit,
                    stdout: .pipe,
                    stderr: .pipe,
                    directory: directory,
                    timeout: timeout,
                    grace: .zero
                )
            )
        } catch {
            throw .execution(executable: executable, reason: "\(error)")
        }
        if output.expired, let timeout {
            throw .execution(executable: executable, reason: "did not end within \(timeout)")
        }
        return (termination: output.status, stdout: Self.captured(output.stdout), stderr: Self.captured(output.stderr))
    }

    internal func bytes(
        _ arguments: [Swift.String],
        credential: Git.Credential,
        at directory: Path::Path
    ) throws(Error) -> [UInt8] {
        let environment = credential.environment(over: Environment.Snapshot.current())
        let output = try result(Git.Credential.configuration + arguments, environment: environment.values, at: directory)
        guard output.termination == .exited(code: 0) else {
            throw .command(
                arguments: arguments,
                termination: output.termination,
                stdout: credential.redacted(output.stdout),
                stderr: credential.redacted(output.stderr)
            )
        }
        return output.stdout
    }

    internal func bytes(
        _ arguments: [Swift.String],
        at directory: Path::Path? = nil
    ) throws(Error) -> [UInt8] {
        let output = try result(arguments, at: directory)
        guard output.termination == .exited(code: 0) else {
            throw .command(
                arguments: arguments,
                termination: output.termination,
                stdout: output.stdout,
                stderr: output.stderr
            )
        }
        return output.stdout
    }

    internal func text(
        _ arguments: [Swift.String],
        at directory: Path::Path? = nil
    ) throws(Error) -> Swift.String {
        var rest = ArraySlice(try bytes(arguments, at: directory)).drop(while: Self.isBlank)
        while let last = rest.last, Self.isBlank(last) {
            rest = rest.dropLast()
        }
        return Swift.String(decoding: rest, as: UTF8.self)
    }

    private static func isBlank(_ byte: UInt8) -> Swift.Bool {
        byte == 32 || byte == 10 || byte == 9 || byte == 13
    }

    private static func captured(_ stream: [UInt8]?) -> [UInt8] {
        stream ?? []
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

    public static let installed: Swift.String = executable(named: "git")

    internal static func executable(named name: Swift.String) -> Swift.String {
        do throws(Process.Error) {
            return try Process.Spawn.Executable.resolve(name)
        } catch {
            return conventionalPath
        }
    }

    #if os(Windows)
        static let conventionalPath = #"C:\Program Files\Git\cmd\git.exe"#
    #else
        static let conventionalPath = "/usr/bin/git"
    #endif
}

extension Git.Client {
    public func initialize(at directory: Path::Path, worktree: Worktree) throws(Error) {
        let path = directory.string
        _ = try bytes(worktree == .omitted ? ["init", "--bare", path] : ["init", path])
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
        let options: [Swift.String] =
            switch mode {
            case .fast: ["--ff-only"]
            case .any: []
            case .ours: ["--strategy=ours", "--no-edit"]
            }
        _ = try bytes(["merge"] + options + [reference], at: directory)
    }

    public func clone(
        _ remote: Swift.String,
        branch: Git.Branch? = nil,
        depth: Cardinal? = nil,
        worktree: Worktree = .created,
        checkout: Checkout = .performed,
        to directory: Path::Path
    ) throws(Error) {
        var arguments = ["clone", "--origin", "origin", "--no-tags"]
        if let branch {
            arguments += ["--single-branch", "--branch", branch.description]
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

    public func branch(_ name: Swift.String, at object: Git.Object.ID, in directory: Path::Path) throws(Error) {
        _ = try bytes(["branch", "--force", name, object.description], at: directory)
    }

    public func `switch`(_ branch: Git.Branch, at directory: Path::Path) throws(Error) {
        _ = try bytes(["switch", branch.description], at: directory)
    }

    public func add(_ paths: [Swift.String], at directory: Path::Path) throws(Error) {
        _ = try bytes(["add", "--"] + paths, at: directory)
    }

    public func add(at directory: Path::Path) throws(Error) {
        _ = try bytes(["add", "--all"], at: directory)
    }

    public func patch(at directory: Path::Path) throws(Error) -> [UInt8] {
        try bytes(["diff", "--cached", "--binary"], at: directory)
    }

    public func staged(at directory: Path::Path) throws(Error) -> [Swift.String] {
        let output = try bytes(["diff", "--cached", "--name-only", "-z"], at: directory)
        return output.split(separator: 0).map { Swift.String(decoding: $0, as: UTF8.self) }
    }

    public func remote(_ name: Swift.String, url: Git.Remote.Location, at directory: Path::Path) throws(Error) {
        _ = try bytes(["remote", "add", name, url.description], at: directory)
    }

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
        _ branch: Git.Branch,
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

    public func head(
        _ reference: Git.Ref.Name,
        at directory: Path::Path
    ) throws(Error) -> Git.Object.ID {
        try head(reference.description, at: directory)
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

    public func base(
        of first: Git.Object.ID,
        and second: Git.Object.ID,
        at directory: Path::Path
    ) throws(Error) -> Git.Object.ID? {
        let arguments = ["merge-base", first.description, second.description]
        let result = try result(arguments, at: directory)
        switch result.termination {
        case .exited(code: 0):
            let value = Swift.String(decoding: result.stdout, as: UTF8.self).filter { !$0.isWhitespace }
            guard let base = Git.Object.ID(rawValue: value) else { throw .object(value) }
            return base

        case .exited(code: 1):
            return nil

        default:
            throw .command(
                arguments: arguments,
                termination: result.termination,
                stdout: result.stdout,
                stderr: result.stderr
            )
        }
    }

    public func changes(since commit: Git.Object.ID, at directory: Path::Path) throws(Error) -> [Swift.String] {
        let output = try bytes(
            ["diff", "--name-only", "-z", "--no-renames", "--no-relative", "--no-ext-diff", commit.description, "--"],
            at: directory
        )
        return output.split(separator: 0).map { Swift.String(decoding: $0, as: UTF8.self) }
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
    public func configure(_ key: Swift.String, _ value: Swift.String, at directory: Path::Path) throws(Error) {
        _ = try bytes(["config", key, value], at: directory)
    }

    public func shallow(at directory: Path::Path) throws(Error) -> Swift.Bool {
        try text(["rev-parse", "--is-shallow-repository"], at: directory) == "true"
    }

    public func unshallow(_ remote: Swift.String, at directory: Path::Path) throws(Error) {
        _ = try bytes(["fetch", "--no-tags", "--unshallow", remote], at: directory)
    }

    public func commits(
        after start: Git.Object.ID,
        through end: Git.Object.ID,
        at directory: Path::Path
    ) throws(Error) -> [Git.Commit] {
        try log(["--reverse", "--no-merges", "\(start)..\(end)"], at: directory)
    }

    public func commits(since: Time.Instant?, limit: Cardinal, at directory: Path::Path) throws(Error) -> [Git.Commit] {
        let bound = ["--max-count=\(limit)"] + (since.map { ["--since=@\($0.seconds)"] } ?? [])
        return try log(bound, at: directory)
    }

    public func parents(limit: Cardinal, at directory: Path::Path) throws(Error) -> [Git.Object.ID: [Git.Object.ID]] {
        let output = try text(["log", "--format=%H %P", "--max-count=\(limit)"], at: directory)
        var parents: [Git.Object.ID: [Git.Object.ID]] = [:]
        for line in output.split(whereSeparator: \.isNewline) {
            var ids: [Git.Object.ID] = []
            for word in line.split(separator: " ") {
                guard let id = Git.Object.ID(rawValue: Swift.String(word)) else { throw .object(Swift.String(word)) }
                ids.append(id)
            }
            if let commit = ids.first { parents[commit] = Swift.Array(ids.dropFirst()) }
        }
        return parents
    }

    public func commits(of file: Git.Path, at directory: Path::Path) throws(Error) -> [Git.Commit] {
        try log(["--follow", "--", file.description], at: directory)
    }

    private func log(_ selection: [Swift.String], at directory: Path::Path) throws(Error) -> [Git.Commit] {
        let output = try bytes(["log", "--format=%H%x00%an%x00%ae%x00%at%x00%B%x00"] + selection, at: directory)
        var fields = ArraySlice(output.split(separator: 0, omittingEmptySubsequences: false))
        var commits: [Git.Commit] = []
        while let object = fields.popFirst(), let name = fields.popFirst(), let address = fields.popFirst(),
            let date = fields.popFirst(), let message = fields.popFirst()
        {
            let hash = Swift.String(decoding: object, as: UTF8.self).filter { !$0.isWhitespace }
            guard let id = Git.Object.ID(rawValue: hash) else { throw .object(hash) }
            let seconds = Swift.String(decoding: date, as: UTF8.self)
            guard let time = Int64(seconds) else { throw .time(seconds) }
            commits.append(
                Git.Commit(
                    id: id,
                    message: Swift.String(decoding: message, as: UTF8.self),
                    author: Git.Commit.Author(
                        name: Swift.String(decoding: name, as: UTF8.self),
                        address: Swift.String(decoding: address, as: UTF8.self)
                    ),
                    time: Time.Instant(secondsSinceUnixEpoch: time)
                )
            )
        }
        return commits
    }

    public func patch(of commit: Git.Object.ID, at directory: Path::Path) throws(Error) -> [UInt8] {
        try bytes(
            ["show", "--format=", "--no-color", "--no-ext-diff", "--no-renames", "--unified=0", commit.description],
            at: directory
        )
    }

    public func contents(of path: Git.Path, at commit: Git.Object.ID, in directory: Path::Path) throws(Error) -> [UInt8]? {
        let result = try result(["show", "\(commit):\(path)"], at: directory)
        guard result.termination == .exited(code: 0) else { return nil }
        return result.stdout
    }

    public func contents(
        of paths: [Git.Path],
        at commit: Git.Object.ID,
        in directory: Path::Path
    ) throws(Error) -> [Git.Path: [UInt8]] {
        guard !paths.isEmpty else { return [:] }
        let arguments = ["cat-file", "--batch=%(objecttype) %(objectsize)", "-Z"]
        let output = try result(
            arguments,
            at: directory,
            input: paths.flatMap { Array("\(commit):\($0)".utf8) + [0] }
        )
        guard output.termination == .exited(code: 0) else {
            throw .command(
                arguments: arguments,
                termination: output.termination,
                stdout: output.stdout,
                stderr: output.stderr
            )
        }
        var contents: [Git.Path: [UInt8]] = [:]
        contents.reserveCapacity(paths.count)
        var rest = ArraySlice(output.stdout)
        for path in paths {
            guard let end = rest.firstIndex(of: 0) else { throw .paths("no answer for \(path)") }
            let answer = Swift.String(decoding: rest[..<end], as: UTF8.self)
            rest = rest[rest.index(after: end)...]
            if answer.hasSuffix(" missing") { continue }
            let words = answer.split(separator: " ")
            guard words.count == 2, let size = words.last.flatMap({ Swift.Int($0) }), size >= 0, size < rest.count else {
                throw .paths("unreadable answer for \(path): \(answer)")
            }
            if words.first == "blob" { contents[path] = Array(rest.prefix(size)) }
            rest = rest.dropFirst(size).dropFirst()
        }
        return contents
    }

    public func parent(of commit: Git.Object.ID, at directory: Path::Path) throws(Error) -> Git.Object.ID? {
        let result = try result(["rev-parse", "--verify", "--quiet", "\(commit)^"], at: directory)
        guard result.termination == .exited(code: 0) else { return nil }
        let value = Swift.String(decoding: result.stdout, as: UTF8.self).filter { !$0.isWhitespace }
        guard let parent = Git.Object.ID(rawValue: value) else { throw .object(value) }
        return parent
    }
}

extension Git.Client {
    public func push(
        _ object: Git.Object.ID,
        to remote: Swift.String,
        as ref: Git.Ref.Name,
        at directory: Path::Path
    ) throws(Error) {
        _ = try bytes(["push", "--quiet", remote, "\(object):\(ref)"], at: directory)
    }

    public func push(
        _ object: Git.Object.ID,
        to remote: Swift.String,
        as ref: Git.Ref.Name,
        credential: Git.Credential,
        at directory: Path::Path
    ) throws(Error) {
        _ = try bytes(["push", "--quiet", remote, "\(object):\(ref)"], credential: credential, at: directory)
    }

    public func apply(_ patch: Path::Path, at directory: Path::Path) throws(Error) {
        _ = try bytes(["apply", "--index", patch.string], at: directory)
    }
}

extension Git.Client {
    public func discard(at directory: Path::Path) throws(Error) {
        _ = try bytes(["reset", "--quiet", "--hard"], at: directory)
        _ = try bytes(["clean", "--quiet", "-d", "--force"], at: directory)
    }
}

extension Git.Client {
    public func add(forcing paths: [Git.Path], at directory: Path::Path) throws(Error) {
        var arguments: [Swift.String] = []
        arguments.reserveCapacity(paths.count + 3)
        arguments.append("add")
        arguments.append("--force")
        arguments.append("--")
        for path in paths {
            arguments.append(path.description)
        }
        _ = try bytes(arguments, at: directory)
    }
}

extension Git.Client: Swift.Equatable {}
extension Git.Client: Swift.Hashable {}

extension Git.Client {
    public func tracked(
        _ path: Path::Path,
        at directory: Path::Path,
        timeout: Swift.Duration
    ) throws(Error) -> Swift.Bool {
        try answers(["--literal-pathspecs", "ls-files", "--error-unmatch", "--", path.string], at: directory, timeout: timeout)
    }

    public func ignored(
        _ path: Path::Path,
        at directory: Path::Path,
        timeout: Swift.Duration
    ) throws(Error) -> Swift.Bool {
        try answers(["check-ignore", "-q", "--", path.string], at: directory, timeout: timeout)
    }

    private func answers(
        _ arguments: [Swift.String],
        at directory: Path::Path,
        timeout: Swift.Duration
    ) throws(Error) -> Swift.Bool {
        let result = try result(arguments, at: directory, timeout: timeout)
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
}
