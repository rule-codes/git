public import Git

extension Git.Command {

    @frozen public enum Source: Equatable, Hashable {
        case held

        case revision(Git.Revision)
    }
}

extension Git.Command.Source {
    public init(_ revision: Git.Revision?) {
        self =
            if let revision, !revision.isHead {
                .revision(revision)
            } else {
                .held
            }
    }
}
