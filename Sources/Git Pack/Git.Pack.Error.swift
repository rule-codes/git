#if Pack
    public import Byte
    public import Git
    public import IETF_RFC_1950
    public import NIST_FIPS_180
    public import Ordinal

    extension Git.Pack {
        public enum Error: Swift::Error, Equatable {
            case truncated(Ordinal)
            case signature
            case version(UInt32)
            case trailing(Ordinal)
            case checksum(stated: NIST.FIPS.`180`.Digest, computed: NIST.FIPS.`180`.Digest)
            case kind(Byte, at: Ordinal)
            case length(Ordinal)
            case limit(Ordinal)
            case compression(IETF.RFC.`1950`.Error, at: Ordinal)
            case base(Ordinal)
            case delta(Git.Pack.Delta.Error, at: Ordinal)
            case missing([Git.Object.ID])
            case circular([Git.Object.ID])
            case index(Ordinal)
            case name(Git.Object.ID)
            case foreign(NIST.FIPS.`180`.Digest)
        }
    }

    extension Git.Pack.Error: Swift.Hashable {}

    extension Git.Pack.Error: CustomStringConvertible {
        public var description: String {
            switch self {
            case .truncated(let position): "The pack ends inside the part that starts at byte \(position)"
            case .signature: "The bytes do not start with PACK"
            case .version(let version): "Version \(version) of the pack format is not read, only 2 and 3"
            case .trailing(let position): "Bytes that belong to no object start at byte \(position)"
            case .checksum(let stated, let computed): "The pack states the checksum \(stated.hex), its bytes give \(computed.hex)"
            case .kind(let kind, let position): "The object at byte \(position) has the unknown kind \(kind.bitPattern)"
            case .length(let position): "The length stated at byte \(position) is not the length of the object"
            case .limit(let position): "The object at byte \(position) is larger than the limit"
            case .compression(let error, let position): "The object at byte \(position) cannot be decompressed: \(error)"
            case .base(let position): "The delta at byte \(position) names a place before it where no object starts"
            case .delta(let error, let position): "The delta at byte \(position) cannot be applied: \(error)"
            case .missing(let objects): "The pack is incomplete, it lacks \(objects)"
            case .circular(let objects): "The pack has deltas that lead back to themselves: \(objects)"
            case .index(let position): "The index does not agree with the pack at byte \(position)"
            case .name(let object): "The content given for the object \(object) is not its content"
            case .foreign(let checksum): "The index belongs to the pack with the checksum \(checksum.hex)"
            }
        }
    }
#endif
