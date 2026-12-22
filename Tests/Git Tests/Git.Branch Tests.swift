import Testing

import Git

@Suite
struct `Git.Branch Tests` {
    @Test
    func `a raw value that names no branch gives none`() {
        #expect(Git.Branch(rawValue: "main")?.rawValue == "main")
        #expect(Git.Branch(rawValue: "-main") == nil)
        #expect(Git.Branch(rawValue: "a..b") == nil)
    }

    @Test
    func `branches sort by their names`() {
        #expect(["topic", "main"].compactMap(Git.Branch.init(rawValue:)).sorted() == ["main", "topic"])
    }
}
