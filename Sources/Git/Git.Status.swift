extension Git {

    public enum Status: Sendable {}
}

extension Git.Status {
    public static func parse(_ bytes: [UInt8]) throws(Error) -> [Entry] {
        var entries: [Entry] = []
        var rest = ArraySlice(bytes)

        while !rest.isEmpty {
            let start = rest.startIndex
            guard rest.count >= 4, let first = rest.popFirst() else {
                throw .syntax(start)
            }
            let position = rest.startIndex
            guard let second = rest.popFirst(), rest.popFirst() == 32 else {
                throw .syntax(start)
            }
            guard let index = Code(rawValue: first) else {
                throw .code(first, start)
            }
            guard let tree = Code(rawValue: second) else {
                throw .code(second, position)
            }

            let path = try Self.path(from: &rest)
            let moved =
                index == .renamed || index == .copied || tree == .renamed || tree == .copied
            let origin = moved ? try Self.path(from: &rest) : nil
            entries.append(.init(index: index, tree: tree, path: path, origin: origin))
        }
        return entries
    }

    private static func path(from rest: inout ArraySlice<UInt8>) throws(Error) -> [UInt8] {
        let path = rest.prefix { $0 != 0 }
        rest = rest.dropFirst(path.count)
        guard !path.isEmpty, rest.popFirst() == 0 else {
            throw .path(path.startIndex)
        }
        return Array(path)
    }
}
