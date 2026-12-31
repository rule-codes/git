public import Git
public import Path

extension Git {

    @frozen public struct Command: Equatable {
        public let directories: [Path::Path]

        public let effects: [Effect]

        public init(directories: [Path::Path], effects: [Effect]) {
            self.directories = directories
            self.effects = effects
        }
    }
}

extension Git.Command {
    public init?(words: [String], input: String? = nil, reading: (Path::Path) -> String? = { _ in nil }) {
        guard words.first == "git" else { return nil }

        var directories: [Path::Path] = []
        var rest = words.dropFirst()
        while let word = rest.first, word.hasPrefix("-") {
            rest = rest.dropFirst()
            switch word {
            case "-C":
                if let value = rest.popFirst() {
                    do throws(Path::Path.Error) {
                        directories.append(try Path::Path(validating: value))
                    } catch {
                    }
                }

            case "-c", "--git-dir", "--work-tree", "--namespace", "--config-env", "--super-prefix":
                rest = rest.dropFirst()

            default:
                break
            }
        }

        let subcommand = rest.popFirst() ?? ""
        self.init(
            directories: directories,
            effects: Self.effects(of: subcommand, arguments: Array(rest), input: input) { file in
                file.below(directories).path.flatMap(reading)
            }
        )
    }

    public func resolved(_ pathspec: Git.Pathspec) -> Git.Pathspec {
        pathspec.below(directories)
    }
}

extension Git.Command: Swift.Hashable {}
