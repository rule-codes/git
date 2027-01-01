#if Pack
    public import Cardinal
    public import Git

    extension Git.Pack.Delta {
        public enum Error: Swift::Error, Equatable {
            case truncated
            case base(Cardinal)
            case copy
            case instruction
            case size(Cardinal)
        }
    }

    extension Git.Pack.Delta.Error: Swift.Hashable {}

    extension Git.Pack.Delta.Error: CustomStringConvertible {
        public var description: String {
            switch self {
            case .truncated: "it ends inside an instruction or a length"
            case .base(let size): "it is made for a base of \(size) bytes, and its base has another length"
            case .copy: "it copies bytes that its base does not have"
            case .instruction: "it holds the reserved instruction 0"
            case .size(let size): "its instructions do not give the \(size) bytes it states"
            }
        }
    }
#endif
