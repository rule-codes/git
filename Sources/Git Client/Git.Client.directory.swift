public import Git
public import Path
internal import Process

extension Git.Client {
    public func origin(containing path: Path::Path) -> Swift.String? {
        guard let directory = Self.directory(containing: path) else { return nil }
        let common = Self.line(of: directory, "commondir").flatMap { Self.resolve($0, against: directory) }
        guard let configuration = Self.contents(of: common ?? directory, "config") else { return nil }
        return Self.origin(configuration: configuration)
    }

    private static func directory(containing path: Path::Path) -> Path::Path? {
        var current = path.string
        while true {
            if let folder = joined(current, ".git") {
                if contents(of: folder, "HEAD") != nil { return folder }
            }
            if let text = joined(current, ".git").flatMap(contents(of:)) {
                let line = firstLine(text)
                if line.hasPrefix("gitdir:"), let base = joined(current) {
                    return resolve(Swift.String(line.dropFirst("gitdir:".count).drop { $0 == " " }), against: base)
                }
            }
            guard let separator = current.utf8.lastIndex(where: separates) else { return nil }
            current = Swift.String(current[..<separator])
        }
    }

    private static func joined(_ prefix: Swift.String, _ suffix: Swift.String? = nil) -> Path::Path? {
        let text =
            if let suffix { prefix + "/" + suffix } else if prefix.isEmpty { "/" } else { prefix }
        do throws(Path::Path.Error) {
            return try Path::Path(validating: text)
        } catch {
            return nil
        }
    }

    private static func separates(_ unit: Swift.UInt8) -> Swift.Bool {
        #if os(Windows)
            unit == UInt8(ascii: "/") || unit == UInt8(ascii: "\\")
        #else
            unit == UInt8(ascii: "/")
        #endif
    }

    private static func resolve(_ named: Swift.String, against base: Path::Path) -> Path::Path? {
        #if os(Windows)
            let absolute = named.utf8.first.map(separates) == true || named.utf8.dropFirst().first == UInt8(ascii: ":")
        #else
            let absolute = named.utf8.first.map(separates) == true
        #endif
        return absolute ? joined(named) : joined(base.string, named)
    }

    private static func line(of folder: Path::Path, _ name: Swift.String) -> Swift.String? {
        contents(of: folder, name).map(firstLine)
    }

    private static func firstLine(_ text: Swift.String) -> Swift.String {
        Swift.String(decoding: text.utf8.prefix { $0 != UInt8(ascii: "\n") && $0 != UInt8(ascii: "\r") }, as: Swift.UTF8.self)
    }

    private static func contents(of folder: Path::Path, _ name: Swift.String) -> Swift.String? {
        joined(folder.string, name).flatMap(contents(of:))
    }

    private static func contents(of location: Path::Path) -> Swift.String? {
        do {
            let descriptor = try Kernel.File.Open.open(
                path: location.view,
                mode: .read,
                permissions: .init(rawValue: 0),
                options: []
            )
            var bytes: [Swift.UInt8] = []
            var buffer = [Swift.UInt8](repeating: 0, count: 4096)
            while true {
                let count = try buffer.withUnsafeMutableBytes { raw in
                    try Swift.Int(clamping: unsafe Kernel.IO.Read.read(descriptor, into: raw))
                }
                if count == 0 { return Swift.String(decoding: bytes, as: Swift.UTF8.self) }
                bytes.append(contentsOf: buffer.prefix(count))
            }
        } catch {
            return nil
        }
    }
}
