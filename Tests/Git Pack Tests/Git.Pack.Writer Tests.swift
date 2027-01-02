#if Pack
    import Byte
    import Foundation
    import Git
    import Git_Pack
    import Ordinal
    import Path
    import Process
    import Testing

    @testable import Git_Client

    @Suite
    struct `Git.Pack.Writer Tests` {
        private typealias Fixture = Git.Pack.Fixture
        private typealias Laws = Git.Pack.Laws

        private static let base = [Byte](utf8: "abcde")

        @Test(arguments: [Git.Pack.Fixture.offsets, Git.Pack.Fixture.names])
        func `the parts of a pack that git wrote give that pack again`(_ bytes: [Byte]) throws {
            #expect(try Laws.isCopied(bytes))
        }

        @Test
        func `written objects are read back, of any length`() throws {
            let blobs = [0, 1, 15, 16, 2_047, 2_048, 262_143, 262_144].map { [Byte](repeating: Byte(bitPattern: 0x61), count: $0) }
            #expect(try Laws.isWritten(blobs.map { ($0, .blob) }))
            #expect(try Laws.isWritten([(Self.base, .tag), (Self.base, .commit), ([], .tree)]))
            #expect(try Laws.isWritten([]))
        }

        @Test(arguments: [100, 127, 128, 129, 16_511, 16_512, 16_513, 2_113_663, 2_113_664])
        func `a base at any distance is found again`(_ distance: Int) throws {
            var bytes: [Byte] = []
            var writer = Git.Pack.Writer(count: 2, into: &bytes)
            let base = writer.position
            try writer.open(.whole(.blob), size: 5, into: &bytes)
            try writer.append([Byte](repeating: Byte(bitPattern: 0), count: distance - 1), into: &bytes)
            let start = writer.position
            #expect(Int(bitPattern: start) == 12 + distance)
            try writer.open(.offset(base), size: 5, into: &bytes)
            let header = try Git.Pack.Header(Array(bytes.dropFirst(Int(bitPattern: start))), at: start)
            #expect(header?.form == .offset(base))
            #expect(header?.size == 5)
        }

        @Test
        func `git takes a written pack`() throws {
            let source = try Git.Pack(Fixture.offsets)
            let blob = try #require(source.entries.first { $0.base == nil && $0.kind == .blob })
            var bytes: [Byte] = []
            var writer = Git.Pack.Writer(count: UInt32(source.entries.count + 2), into: &bytes)
            var place = writer.position
            for entry in source.entries {
                if entry.id == blob.id { place = writer.position }
                try writer.write(try #require(try source.content(of: entry.id)), kind: entry.kind, into: &bytes)
            }
            try writer.write(Fixture.delta(base: 231, size: 3, [0x90, 3]), form: .offset(place), into: &bytes)
            try writer.write(Fixture.delta(base: 231, size: 4, [0x90, 4]), form: .name(blob.id), into: &bytes)
            _ = try writer.finish(into: &bytes)

            let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            defer { #expect(throws: Never.self) { try FileManager.default.removeItem(at: root) } }
            let repository = try Path::Path(validating: root.path)
            let client = Git.Client()
            try client.initialize(at: repository, worktree: .omitted)
            let taken = try client.result(["index-pack", "--stdin", "--strict"], at: repository, input: bytes.map(\.bitPattern))
            #expect(taken.termination == .exited(code: 0))
            let listed = try client.result(
                ["cat-file", "--batch-all-objects", "--batch-check=%(objectname) %(objecttype) %(objectsize)"],
                at: repository
            )
            let expected = try Git.Pack(bytes).entries.map { "\($0.id) \($0.kind) \($0.size)\n" }.sorted().joined()
            #expect(String(decoding: listed.stdout, as: UTF8.self) == expected)
            let checked = try client.result(["fsck", "--full", "--strict"], at: repository)
            #expect(checked.termination == .exited(code: 0))
        }

        @Test
        func `what a pack cannot hold is refused`() throws {
            var bytes: [Byte] = []
            var writer = Git.Pack.Writer(count: 1, into: &bytes)
            let long = try Git.Object.ID(String(repeating: "a", count: 64))
            #expect(throws: Git.Pack.Writer.Error.length(12)) { try writer.append(Self.base, into: &bytes) }
            #expect(throws: Git.Pack.Writer.Error.base(12)) { try writer.write(Self.base, form: .offset(12), into: &bytes) }
            #expect(throws: Git.Pack.Writer.Error.base(11)) { try writer.write(Self.base, form: .offset(11), into: &bytes) }
            #expect(throws: Git.Pack.Writer.Error.name(long)) { try writer.write(Self.base, form: .name(long), into: &bytes) }
            #expect(bytes.count == 12)
            try writer.write(Self.base, kind: .blob, into: &bytes)
            #expect(throws: Git.Pack.Writer.Error.count(stated: 1, written: 2)) {
                try writer.write(Self.base, kind: .blob, into: &bytes)
            }
            let empty = Git.Pack.Writer(count: 1, into: &bytes)
            #expect(throws: Git.Pack.Writer.Error.count(stated: 1, written: 0)) { _ = try empty.finish(into: &bytes) }
        }

        @Test
        func `an error says what is wrong`() throws {
            let id = try Git.Object.ID("350f2822551f43f17fb28687f317642f63abd3c3")
            let texts: [(Git.Pack.Writer.Error, String)] = [
                (.base(1), "No object written before this one starts at byte 1"),
                (.name(id), "The name \(id) has no 40 digits, so a pack cannot hold it"),
                (.length(1), "No object is open for the bytes at byte 1"),
                (.count(stated: 1, written: 2), "The pack states 1 objects and 2 were written"),
            ]
            for (error, text) in texts { #expect(error.description == text) }
        }
    }
#endif
