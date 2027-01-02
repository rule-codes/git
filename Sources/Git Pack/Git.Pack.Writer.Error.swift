#if Pack
    public import Cardinal
    public import Git
    public import Ordinal

    extension Git.Pack.Writer {
        public enum Error: Swift::Error, Equatable {
            case base(Ordinal)
            case name(Git.Object.ID)
            case length(Ordinal)
            case count(stated: Cardinal, written: Cardinal)
        }
    }

    extension Git.Pack.Writer.Error: Swift.Hashable {}

    extension Git.Pack.Writer.Error: CustomStringConvertible {
        public var description: String {
            switch self {
            case .base(let position): "No object written before this one starts at byte \(position)"
            case .name(let object): "The name \(object) has no 40 digits, so a pack cannot hold it"
            case .length(let position): "No object is open for the bytes at byte \(position)"
            case .count(let stated, let written): "The pack states \(stated) objects and \(written) were written"
            }
        }
    }
#endif
