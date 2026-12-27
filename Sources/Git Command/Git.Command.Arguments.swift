internal import Git

extension Git.Command {

    internal struct Arguments {
        internal private(set) var options: [String: [String]] = [:]

        internal private(set) var leading: [String] = []

        internal private(set) var trailing: [String]?

        internal init(_ words: [String], valued: Set<String> = []) {
            var rest = ArraySlice(words)
            while let word = rest.popFirst() {
                if trailing != nil {
                    trailing?.append(word)
                } else if word == "--" {
                    trailing = []
                } else if word.hasPrefix("--") {
                    if let equals = word.firstIndex(of: "=") {
                        options[String(word[..<equals]), default: []].append(String(word[word.index(after: equals)...]))
                    } else if valued.contains(word), let value = rest.popFirst() {
                        options[word, default: []].append(value)
                    } else {
                        options[word, default: []].append("")
                    }
                } else if word.hasPrefix("-"), word.count > 1 {
                    var letters = word.dropFirst()
                    while let letter = letters.popFirst() {
                        let name = "-" + String(letter)
                        guard valued.contains(name) else {
                            options[name, default: []].append("")
                            continue
                        }
                        if !letters.isEmpty {
                            options[name, default: []].append(String(letters))
                        } else if let value = rest.popFirst() {
                            options[name, default: []].append(value)
                        }
                        break
                    }
                } else {
                    leading.append(word)
                }
            }
        }
    }
}

extension Git.Command.Arguments {
    internal var operands: [String] {
        if let trailing { leading + trailing } else { leading }
    }

    internal func has(_ names: String...) -> Bool {
        names.contains { options[$0] != nil }
    }

    internal func value(_ names: String...) -> String? {
        for name in names {
            if let value = options[name]?.last {
                return value
            }
        }
        return nil
    }
}
