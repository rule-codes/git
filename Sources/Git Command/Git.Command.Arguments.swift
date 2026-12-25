internal import Git

extension Git.Command {

    internal struct Arguments {
        internal private(set) var options: [String: [String]] = [:]

        internal private(set) var operands: [String] = []

        internal private(set) var separator: Int?

        internal init(_ words: [String], valued: Set<String> = []) {
            var rest = ArraySlice(words)
            while let word = rest.popFirst() {
                if separator != nil {
                    operands.append(word)
                } else if word == "--" {
                    separator = operands.count
                } else if word.hasPrefix("--") {
                    let parts = word.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
                    let name = String(parts[0])
                    if parts.count == 2 {
                        options[name, default: []].append(String(parts[1]))
                    } else if valued.contains(name), let value = rest.popFirst() {
                        options[name, default: []].append(value)
                    } else {
                        options[name, default: []].append("")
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
                    operands.append(word)
                }
            }
        }
    }
}

extension Git.Command.Arguments {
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
