internal import Git

extension Git.Client {
    internal struct Configuration {
        private var bytes: Swift.ArraySlice<Swift.UInt8>
    }

    internal static func origin(configuration text: Swift.String) -> Swift.String? {
        var configuration = Configuration(text)
        return configuration.origin()
    }
}

extension Git.Client.Configuration {
    internal init(_ text: Swift.String) {
        self.bytes = Swift.ArraySlice(text.utf8)
    }

    fileprivate mutating func origin() -> Swift.String? {
        var within = false
        while let byte = bytes.first {
            switch byte {
            case UInt8(ascii: " "), UInt8(ascii: "\t"), UInt8(ascii: "\r"), UInt8(ascii: "\n"):
                bytes.removeFirst()

            case UInt8(ascii: "#"), UInt8(ascii: ";"):
                skipLine()

            case UInt8(ascii: "["):
                bytes.removeFirst()
                within = header()

            default:
                let key = name()
                skipBlanks()
                guard !key.isEmpty, bytes.first == UInt8(ascii: "=") else {
                    skipLine()
                    continue
                }
                bytes.removeFirst()
                let value = value()
                if within, key == "url" { return value }
            }
        }
        return nil
    }

    private mutating func header() -> Swift.Bool {
        let section = name()
        skipBlanks()
        var subsection: Swift.String?
        if bytes.first == UInt8(ascii: "\"") {
            bytes.removeFirst()
            var text: [Swift.UInt8] = []
            text.reserveCapacity(16)
            while let byte = bytes.first, byte != UInt8(ascii: "\n") {
                bytes.removeFirst()
                if byte == UInt8(ascii: "\"") { break }
                if byte == UInt8(ascii: "\\"), let escaped = bytes.popFirst() {
                    text.append(escaped)
                } else {
                    text.append(byte)
                }
            }
            subsection = Swift.String(decoding: text, as: Swift.UTF8.self)
        }
        guard bytes.first == UInt8(ascii: "]") else {
            skipLine()
            return false
        }
        bytes.removeFirst()
        guard let subsection else { return section == "remote.origin" }
        return section == "remote" && subsection == "origin"
    }

    private mutating func name() -> Swift.String {
        var text: [Swift.UInt8] = []
        text.reserveCapacity(16)
        while let byte = bytes.first {
            switch byte {
            case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "-"),
                UInt8(ascii: "."):
                text.append(byte)

            case UInt8(ascii: "A")...UInt8(ascii: "Z"):
                text.append(byte - UInt8(ascii: "A") + UInt8(ascii: "a"))

            default:
                return Swift.String(decoding: text, as: Swift.UTF8.self)
            }
            bytes.removeFirst()
        }
        return Swift.String(decoding: text, as: Swift.UTF8.self)
    }

    private mutating func value() -> Swift.String {
        var text: [Swift.UInt8] = []
        var blanks: [Swift.UInt8] = []
        text.reserveCapacity(64)
        blanks.reserveCapacity(4)
        var quoted = false
        skipBlanks()
        while let byte = bytes.popFirst(), byte != UInt8(ascii: "\n") {
            switch byte {
            case UInt8(ascii: "#") where !quoted, UInt8(ascii: ";") where !quoted:
                skipLine()
                return Swift.String(decoding: text, as: Swift.UTF8.self)

            case UInt8(ascii: " ") where !quoted, UInt8(ascii: "\t") where !quoted, UInt8(ascii: "\r") where !quoted:
                blanks.append(byte)
                continue

            default:
                break
            }
            text.append(contentsOf: blanks)
            blanks.removeAll(keepingCapacity: true)
            switch byte {
            case UInt8(ascii: "\""):
                quoted.toggle()

            case UInt8(ascii: "\\"):
                if bytes.first == UInt8(ascii: "\r") { bytes.removeFirst() }
                switch bytes.popFirst() {
                case UInt8(ascii: "\n"), nil: break
                case UInt8(ascii: "n"): text.append(UInt8(ascii: "\n"))
                case UInt8(ascii: "t"): text.append(UInt8(ascii: "\t"))
                case UInt8(ascii: "b"): text.append(0x08)
                case .some(let escaped): text.append(escaped)
                }

            default:
                text.append(byte)
            }
        }
        return Swift.String(decoding: text, as: Swift.UTF8.self)
    }

    private mutating func skipBlanks() {
        while bytes.first == UInt8(ascii: " ") || bytes.first == UInt8(ascii: "\t") {
            bytes.removeFirst()
        }
    }

    private mutating func skipLine() {
        while let byte = bytes.popFirst(), byte != UInt8(ascii: "\n") {}
    }
}
