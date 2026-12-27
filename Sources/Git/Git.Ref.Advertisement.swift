extension Git.Ref {

    @frozen public struct Advertisement: Equatable {
        public let object: Git.Object.ID
        public let name: Git.Ref.Name

        public let isPeeled: Bool

        public init(object: Git.Object.ID, name: Git.Ref.Name, isPeeled: Bool = false) {
            self.object = object
            self.name = name
            self.isPeeled = isPeeled
        }
    }
}

extension Git.Ref.Advertisement {
    static let peeledSuffix = "^{}"

    public static func parse(_ bytes: [UInt8]) throws(Error) -> [Self] {
        var records: [Self] = []
        var rest = ArraySlice(bytes)

        while !rest.isEmpty {
            let line = rest.prefix { $0 != 10 }
            rest = rest.dropFirst(line.count).dropFirst()
            if !line.isEmpty {
                guard let tab = line.firstIndex(of: 9),
                    line[line.index(after: tab)...].firstIndex(of: 9) == nil
                else {
                    throw .syntax(line.startIndex)
                }
                let objectText = String(decoding: line[..<tab], as: UTF8.self)
                let nameText = String(decoding: line[line.index(after: tab)...], as: UTF8.self)
                guard let object = Git.Object.ID(rawValue: objectText) else {
                    throw .object(objectText)
                }
                let isPeeled = nameText.hasSuffix(Self.peeledSuffix)
                let refText = isPeeled ? String(nameText.dropLast(Self.peeledSuffix.count)) : nameText
                guard let name = Git.Ref.Name(rawValue: refText) else {
                    throw .name(nameText)
                }
                records.append(.init(object: object, name: name, isPeeled: isPeeled))
            }
        }
        return records
    }
}

extension Git.Ref.Advertisement: Swift.Hashable {}
