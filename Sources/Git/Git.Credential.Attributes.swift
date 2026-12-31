extension Git.Credential {
    public struct Attributes: Sendable, Equatable {
        public private(set) var all: [Git.Credential.Attribute]

        public init(_ all: [Git.Credential.Attribute] = []) {
            self.all = all
        }
    }
}

extension Git.Credential.Attributes {
    public init(parsing text: Swift.String) throws(Error) {
        var all: [Git.Credential.Attribute] = []
        var rest = Substring(text).utf8
        while !rest.isEmpty {
            let line: Substring.UTF8View
            if let end = rest.firstIndex(of: 10) {
                line = rest[..<end]
                rest = rest[rest.index(after: end)...]
            } else {
                line = rest
                rest = rest.prefix(0)
            }
            if line.isEmpty { break }
            guard let equals = line.firstIndex(of: 61) else { throw .line }
            let key = try Git.Credential.Attribute.Key(Swift.String(Substring(line[..<equals])))
            let value = Swift.String(Substring(line[line.index(after: equals)...]))
            all.append(try Git.Credential.Attribute(key: key, value: value))
        }
        self.init(all)
    }

    public var text: Swift.String {
        var text = ""
        for attribute in all {
            text += attribute.key.description
            text += "="
            text += attribute.value
            text += "\n"
        }
        text += "\n"
        return text
    }

    public mutating func append(_ value: Swift.String, for key: Git.Credential.Attribute.Key) throws(Error) {
        all.append(try Git.Credential.Attribute(key: key, value: value))
    }

    public subscript(key: Git.Credential.Attribute.Key) -> Swift.String? {
        all.last { $0.key == key }?.value
    }

    public func values(for key: Git.Credential.Attribute.Key) -> [Swift.String] {
        all.reduce(into: []) { values, attribute in
            guard attribute.key == key else { return }
            if attribute.value.isEmpty {
                values.removeAll()
            } else {
                values.append(attribute.value)
            }
        }
    }
}

extension Git.Credential.Attributes: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: Swift.String {
        var description = ""
        for attribute in all {
            if !description.isEmpty { description += " " }
            description += attribute.description
        }
        return description
    }

    public var debugDescription: Swift.String { description }
}

#if !hasFeature(Embedded)
    extension Git.Credential.Attributes: CustomReflectable {
        public var customMirror: Mirror { Mirror(self, children: ["all": all]) }
    }
#endif

extension Git.Credential.Attributes: Swift.Hashable {}
