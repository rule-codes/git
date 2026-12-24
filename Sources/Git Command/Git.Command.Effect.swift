public import Git

extension Git.Command {

    @frozen public enum Effect: Equatable, Hashable {
        case writes(Git.Pathspec)

        case removes(Git.Pathspec)

        case restores([Git.Pathspec], from: Source)

        case tree

        case patch

        case forces([Git.Pathspec])

        case shows(Git.Pathspec, at: Git.Revision?)
    }
}
