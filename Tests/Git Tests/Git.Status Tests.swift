import Testing

@testable import Git

enum `Git.Status Tests` {}

extension `Git.Status Tests` {
    @Suite
    struct Test {
        @Test
        func `ordinary and renamed entries are parsed without path decoding`() throws {
            let bytes = Array(" M file with space.swift\0R  new.swift\0old.swift\0".utf8)
            let entries = try Git.Status.parse(bytes)

            #expect(entries.count == 2)
            #expect(entries[0].tree == .modified)
            #expect(entries[0].path == Array("file with space.swift".utf8))
            #expect(entries[1].index == .renamed)
            #expect(entries[1].path == Array("new.swift".utf8))
            #expect(entries[1].origin == Array("old.swift".utf8))
        }

        @Test
        func `truncated entry is rejected`() {
            #expect(throws: Git.Status.Error.self) {
                try Git.Status.parse(Array(" M path".utf8))
            }
        }

        @Test(arguments: [
            (" M", Git.Status.Error.syntax(0)), (" M a\0?? ", .syntax(5)), (" M_a\0", .syntax(0)),
            ("x  a\0", .code(120, 0)), (" x a\0", .code(120, 1)), (" M a\0Mx b\0", .code(120, 6)),
            (" M path", .path(3)), (" M \0", .path(3)), ("R  a\0", .path(5)), ("R  a\0\0", .path(5)), ("R  a\0b", .path(5)),
        ])
        func `an entry that cannot be read throws what is wrong and where`(_ text: String, _ error: Git.Status.Error) {
            #expect(throws: error) { try Git.Status.parse(Array(text.utf8)) }
        }

        @Test(arguments: ["R  ", " R ", "C  ", " C "])
        func `an entry that moved in the index or in the tree names its origin`(_ code: String) throws {
            let entries = try Git.Status.parse(Array("\(code)b\0a\0?? c\0".utf8))
            #expect(entries.map(\.path) == [Array("b".utf8), Array("c".utf8)])
            #expect(entries.map(\.origin) == [Array("a".utf8), nil])
        }

        @Test
        func `no entries are read from nothing`() throws {
            #expect(try Git.Status.parse([]).isEmpty)
        }
    }
}
