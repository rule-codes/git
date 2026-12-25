import Git
import Testing

@Suite struct `Git.Remote.Location Tests` {
    @Test(arguments: ["https://example.com/owner/name", "git@example.com:owner/name.git", "../name", "/srv/git/name"])
    func `what git takes as a remote is kept as written`(_ text: String) throws {
        #expect(try Git.Remote.Location(text).rawValue == text)
    }

    @Test(arguments: ["", "-oProxyCommand=true", "--upload-pack=x", "a\u{0}b"])
    func `what git would read as an option or cannot take is refused`(_ text: String) {
        #expect(throws: Git.Remote.Location.Error.invalid(text)) { try Git.Remote.Location(text) }
        #expect(Git.Remote.Location(rawValue: text) == nil)
    }
}
