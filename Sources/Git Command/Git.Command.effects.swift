internal import Git

extension Git.Command {
    internal static func effects(
        of subcommand: String,
        arguments words: [String],
        input: String?,
        reading: (Git.Pathspec) -> String?
    ) -> [Effect] {
        switch subcommand {
        case "mv":
            return moved(Arguments(words))

        case "rm":
            let arguments = Arguments(words)
            guard !arguments.has("--cached", "-n", "--dry-run") else { return [] }
            return arguments.operands.map { .removes(Git.Pathspec($0)) }

        case "checkout":
            return checkedOut(Arguments(words, valued: ["-b", "-B", "--orphan", "--pathspec-from-file"]))

        case "restore":
            return restored(Arguments(words, valued: ["-s", "--source", "--pathspec-from-file"]))

        case "apply":
            return applied(
                Arguments(words, valued: ["-p", "-C", "--directory", "--exclude", "--include", "--whitespace"]),
                input: input,
                reading: reading
            )

        case "am":
            return mailed(
                Arguments(words, valued: ["-p", "-C", "--directory", "--exclude", "--include", "--whitespace"]),
                input: input,
                reading: reading
            )

        case "stash":
            return stashed(words)

        case "reset":
            return Arguments(words).has("--hard", "--merge", "--keep") ? [.tree] : []

        case "pull":
            return Arguments(words).has("--dry-run") ? [] : [.tree]

        case "merge", "rebase", "cherry-pick", "revert":
            return Arguments(words).has("--quit") ? [] : [.tree]

        case "switch":
            let arguments = Arguments(words, valued: ["-c", "-C", "--create", "--force-create", "--orphan"])
            return arguments.operands.isEmpty && !arguments.has("--orphan") ? [] : [.tree]

        case "add":
            return added(Arguments(words, valued: ["--chmod", "--pathspec-from-file"]))

        case "show":
            return Arguments(words).operands.compactMap(shown)

        default:
            return []
        }
    }

    private static func moved(_ arguments: Arguments) -> [Effect] {
        guard !arguments.has("-n", "--dry-run"), let destination = arguments.operands.last else { return [] }
        let sources = arguments.operands.dropLast()
        guard !sources.isEmpty else { return [] }

        let isFolder = sources.count > 1 || destination.hasSuffix("/")
        return sources.flatMap { source -> [Effect] in
            var target = destination
            if isFolder, let name = Self.name(of: source) {
                target = (destination.hasSuffix("/") ? destination : destination + "/") + String(name)
            }
            return [.removes(Git.Pathspec(source)), .writes(Git.Pathspec(target))]
        }
    }

    private static func checkedOut(_ arguments: Arguments) -> [Effect] {
        let operands = arguments.leading
        if let trailing = arguments.trailing {
            guard !trailing.isEmpty else { return operands.isEmpty ? [] : [.tree] }
            let revision = operands.first.map { Git.Revision($0) }
            return [.restores(trailing.map { Git.Pathspec($0) }, from: Source(revision))]
        }

        if arguments.has("-b", "-B", "--orphan") {
            return operands.isEmpty && !arguments.has("--orphan") ? [] : [.tree]
        }
        guard let first = operands.first else { return [] }

        if namesPath(first) {
            return [.restores(operands.map { Git.Pathspec($0) }, from: .held)]
        }
        guard operands.count > 1 else { return [.tree] }
        let paths = operands.dropFirst().map { Git.Pathspec($0) }
        return [.restores(paths, from: Source(Git.Revision(first)))]
    }

    private static func namesPath(_ word: String) -> Bool {
        if word == "." || word == ".." || word.hasSuffix("/") || word.hasPrefix("./") || word.hasPrefix("../") {
            return true
        }
        if word.hasPrefix(":") || word.contains(where: { $0 == "*" || $0 == "?" || $0 == "[" }) {
            return true
        }
        guard let name = name(of: word), let dot = name.lastIndex(of: ".") else { return false }
        let suffix = name[name.index(after: dot)...]
        return suffix.count > 1 && suffix.allSatisfy(\.isLetter)
    }

    private static func restored(_ arguments: Arguments) -> [Effect] {
        if arguments.has("-S", "--staged"), !arguments.has("-W", "--worktree") { return [] }
        let paths = arguments.operands.map { Git.Pathspec($0) }
        guard !paths.isEmpty else { return [] }
        let revision = arguments.value("-s", "--source").map { Git.Revision($0) }
        return [.restores(paths, from: Source(revision))]
    }

    private static func applied(_ arguments: Arguments, input: String?, reading: (Git.Pathspec) -> String?) -> [Effect] {
        let reports = arguments.has("--check", "--stat", "--numstat", "--summary") && !arguments.has("--apply")
        guard !reports, !arguments.has("--cached") else { return [] }
        return patched(arguments, input: text(arguments.operands, input: input, reading: reading))
    }

    private static func mailed(_ arguments: Arguments, input: String?, reading: (Git.Pathspec) -> String?) -> [Effect] {
        if arguments.has("--abort") { return [.tree] }
        if arguments.has("--continue", "-r", "--resolved", "--skip", "--quit", "--show-current-patch") { return [] }
        return patched(arguments, input: text(arguments.operands, input: input, reading: reading))
    }

    private static func text(_ operands: [String], input: String?, reading: (Git.Pathspec) -> String?) -> String? {
        guard !operands.isEmpty else { return input }
        var text = ""
        for operand in operands {
            guard let part = operand == "-" ? input : reading(Git.Pathspec(operand)) else { return nil }
            text += part + "\n"
        }
        return text
    }

    private static func patched(_ arguments: Arguments, input: String?) -> [Effect] {
        guard let input else { return [.patch] }
        let patch = Patch(
            input,
            strip: arguments.value("-p").flatMap { Int($0) } ?? 1,
            directory: arguments.value("--directory"),
            isReversed: arguments.has("-R", "--reverse")
        )
        return patch?.effects ?? []
    }

    private static func stashed(_ words: [String]) -> [Effect] {
        var rest = ArraySlice(words)
        var verb = "push"
        if let first = rest.first, !first.hasPrefix("-") {
            verb = first
            rest = rest.dropFirst()
        }
        switch verb {
        case "pop", "apply", "branch":
            return [.tree]

        case "push", "save":
            let arguments = Arguments(Array(rest), valued: ["-m", "--message", "--pathspec-from-file"])
            if arguments.has("-S", "--staged") { return [.tree] }
            guard verb == "push", !arguments.operands.isEmpty else { return [.tree] }
            return [.restores(arguments.operands.map { Git.Pathspec($0) }, from: .held)]

        default:
            return []
        }
    }

    private static func added(_ arguments: Arguments) -> [Effect] {
        guard arguments.has("-f", "--force"), !arguments.has("-n", "--dry-run") else { return [] }
        if !arguments.operands.isEmpty {
            return [.forces(arguments.operands.map { Git.Pathspec($0) })]
        }
        return arguments.has("-A", "--all") ? [.forces([Git.Pathspec(".")])] : []
    }

    private static func shown(_ operand: String) -> Effect? {
        guard let colon = operand.firstIndex(of: ":") else { return nil }
        var path = operand[operand.index(after: colon)...]
        var revision: Git.Revision? = Git.Revision(String(operand[..<colon]))
        if colon == operand.startIndex {
            revision = nil
            if path.count > 2, path.dropFirst().first == ":", path.first?.isNumber == true {
                path = path.dropFirst(2)
            }
        }
        guard !path.isEmpty else { return nil }
        return .shows(Git.Pathspec(String(path)), at: revision)
    }

    private static func name(of path: String) -> Substring? {
        var rest = Substring(path)
        while rest.last == "/" {
            rest = rest.dropLast()
        }
        guard let slash = rest.lastIndex(of: "/") else { return rest.isEmpty ? nil : rest }
        return rest[rest.index(after: slash)...]
    }
}
