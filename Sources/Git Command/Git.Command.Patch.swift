internal import Git

extension Git.Command {

    internal struct Patch {
        internal private(set) var effects: [Effect] = []

        internal init?(_ text: String, strip: Int, directory: String?, isReversed: Bool) {
            guard strip >= 0 else { return nil }
            var old: Substring?
            var renamedFrom: Substring?
            for line in text.split(whereSeparator: \.isNewline) {
                if line.hasPrefix("--- ") {
                    old = line.dropFirst(4)
                    continue
                }
                defer { old = nil }

                if line.hasPrefix("+++ "), let before = old {
                    let after = line.dropFirst(4)
                    let source = Self.path(isReversed ? after : before, strip: strip, directory: directory)
                    if let target = Self.path(isReversed ? before : after, strip: strip, directory: directory) {
                        append(.writes(target))
                    } else if let source {
                        append(.removes(source))
                    }
                } else if line.hasPrefix("rename from ") {
                    renamedFrom = line.dropFirst(12)
                } else if line.hasPrefix("rename to "), let from = renamedFrom {
                    let to = line.dropFirst(10)
                    let kept = strip > 0 ? strip - 1 : 0
                    if let source = Self.path(isReversed ? to : from, strip: kept, directory: directory) {
                        append(.removes(source))
                    }
                    if let target = Self.path(isReversed ? from : to, strip: kept, directory: directory) {
                        append(.writes(target))
                    }
                    renamedFrom = nil
                }
            }
        }
    }
}

extension Git.Command.Patch {
    private mutating func append(_ effect: Git.Command.Effect) {
        if !effects.contains(effect) {
            effects.append(effect)
        }
    }

    private static func path(_ field: Substring, strip: Int, directory: String?) -> Git.Pathspec? {
        let name = Self.name(field)
        guard name != "/dev/null" else { return nil }
        let components = name.split(separator: "/", omittingEmptySubsequences: false).dropFirst(strip)
        guard !components.isEmpty else { return nil }
        let stripped = components.joined(separator: "/")
        guard let directory else { return Git.Pathspec(stripped) }
        return Git.Pathspec((directory.hasSuffix("/") ? directory : directory + "/") + stripped)
    }

    private static func name(_ field: Substring) -> String {
        guard field.first == "\"" else {
            return String(field.prefix { $0 != "\t" })
        }
        var bytes: [UInt8] = []
        var rest = field.utf8.dropFirst()
        while let byte = rest.popFirst(), byte != UInt8(ascii: "\"") {
            guard byte == UInt8(ascii: "\\"), let escaped = rest.popFirst() else {
                bytes.append(byte)
                continue
            }
            switch escaped {
            case UInt8(ascii: "t"): bytes.append(9)
            case UInt8(ascii: "n"): bytes.append(10)

            case UInt8(ascii: "0")...UInt8(ascii: "7"):
                var value = escaped & 7
                for _ in 0..<2 {
                    guard let digit = rest.first, digit & 0xF8 == UInt8(ascii: "0") else { break }
                    value = value << 3 | digit & 7
                    rest = rest.dropFirst()
                }
                bytes.append(value)

            default: bytes.append(escaped)
            }
        }
        return String(decoding: bytes, as: UTF8.self)
    }
}
