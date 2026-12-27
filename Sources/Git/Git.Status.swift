extension Git {

    public enum Status: Sendable {}
}

extension Git.Status {
    public static func parse(_ bytes: [UInt8]) throws(Error) -> [Entry] {
        var entries: [Entry] = []
        var rest = bytes.indices

        while let start = rest.popFirst() {
            guard let position = rest.popFirst(), let space = rest.popFirst(), !rest.isEmpty, bytes[space] == 32 else {
                throw .syntax(start)
            }
            let first = bytes[start]
            guard let index = Code(rawValue: first) else {
                throw .code(first, start)
            }
            let second = bytes[position]
            guard let tree = Code(rawValue: second) else {
                throw .code(second, position)
            }

            let path = try Self.path(in: bytes, from: &rest)
            let moved =
                index == .renamed || index == .copied || tree == .renamed || tree == .copied
            let origin = moved ? try Self.path(in: bytes, from: &rest) : nil
            entries.append(.init(index: index, tree: tree, path: path, origin: origin))
        }
        return entries
    }

    @inline(__always)
    private static func path(in bytes: [UInt8], from rest: inout Range<Int>) throws(Error) -> [UInt8] {
        let text = bytes[rest]
        guard let end = text.firstIndex(of: 0), end != text.startIndex else {
            throw .path(text.startIndex)
        }
        rest = text[text.index(after: end)...].indices
        return Array(text[..<end])
    }
}
