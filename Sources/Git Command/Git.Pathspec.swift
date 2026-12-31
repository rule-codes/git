public import Git
internal import Path

extension Git {

    @frozen public struct Pathspec: Equatable, Hashable, RawRepresentable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }
}

extension Git.Pathspec {
    public init(_ rawValue: String) {
        self.init(rawValue: rawValue)
    }

    internal var path: Path::Path? {
        Path::Path(checking: rawValue)
    }

    internal func below(_ directories: [Path::Path]) -> Self {
        Self(
            directories.reversed().reduce(rawValue) { word, directory in
                word.hasPrefix("/") ? word : directory.description + "/" + word
            }
        )
    }
}
