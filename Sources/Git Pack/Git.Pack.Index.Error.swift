#if Pack
    public import Byte
    public import Git
    public import NIST_FIPS_180

    extension Git.Pack.Index {
        public enum Error: Swift::Error, Equatable {
            case truncated
            case signature
            case version(UInt32)
            case trailing
            case checksum(stated: NIST.FIPS.`180`.Digest, computed: NIST.FIPS.`180`.Digest)
            case count(Byte)
            case order(Git.Object.ID)
            case position(Git.Object.ID)
        }
    }

    extension Git.Pack.Index.Error: Swift.Hashable {}

    extension Git.Pack.Index.Error: CustomStringConvertible {
        public var description: String {
            switch self {
            case .truncated: "The index ends before the objects it counts"
            case .signature: "The bytes do not start with the signature of an index of version 2"
            case .version(let version): "Version \(version) of the index format is not read, only 2"
            case .trailing: "The index has bytes that belong to no object"
            case .checksum(let stated, let computed): "The index states the checksum \(stated.hex), its bytes give \(computed.hex)"
            case .count(let first): "The index counts its objects wrongly at the first byte \(first.bitPattern)"
            case .order(let object): "The object \(object) stands out of order in the index"
            case .position(let object): "The index gives no usable position for the object \(object)"
            }
        }
    }
#endif
