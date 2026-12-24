import Foundation
import Git
import Path

@testable import Git_Client

extension Git {
    enum Fixture {}
}

extension Git.Fixture {
    struct Error: Swift.Error, CustomStringConvertible {
        let description: Swift.String
    }

    static func makeRoot() throws(Error) -> Path::Path {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        do {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            return try Path::Path(validating: root.path)
        } catch {
            throw Error(description: "\(error)")
        }
    }

    static func remove(_ path: Path::Path) {
        do {
            try FileManager.default.removeItem(atPath: path.string)
        } catch {
        }
    }

    static func path(_ base: Path::Path, _ component: Swift.String) throws(Error) -> Path::Path {
        do {
            return try Path::Path(
                validating: URL(fileURLWithPath: base.string).appending(path: component).path
            )
        } catch {
            throw Error(description: "\(error)")
        }
    }

    static func write(_ contents: Swift.String, to path: Path::Path) throws(Error) {
        do {
            try contents.write(toFile: path.string, atomically: true, encoding: .utf8)
        } catch {
            throw Error(description: "\(error)")
        }
    }

    static func executable(_ path: Path::Path) throws(Error) {
        do {
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: path.string)
        } catch {
            throw Error(description: "\(error)")
        }
    }

    static func read(_ path: Path::Path) throws(Error) -> Swift.String {
        do {
            return try Swift.String(contentsOfFile: path.string, encoding: .utf8)
                .replacingOccurrences(of: "\r\n", with: "\n")
        } catch {
            throw Error(description: "\(error)")
        }
    }

    static func move(_ source: Path::Path, to destination: Path::Path) throws(Error) {
        do {
            try FileManager.default.moveItem(atPath: source.string, toPath: destination.string)
        } catch {
            throw Error(description: "\(error)")
        }
    }

    static func exists(_ path: Path::Path) -> Bool {
        FileManager.default.fileExists(atPath: path.string)
    }

    static func unique(_ prefix: Swift.String, _ suffix: Swift.String) -> Swift.String {
        "\(prefix)\(UUID().uuidString)\(suffix)"
    }
}
