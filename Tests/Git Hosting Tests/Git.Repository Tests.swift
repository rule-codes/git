import Git
import Git_Hosting
import Testing

@Suite struct `Git.Repository Tests` {
    @Test(arguments: [("owner/name", "owner", "name"), ("Owner/a.b-c", "Owner", "a.b-c"), ("o/é", "o", "é")])
    func `a repository is read from its owner and its name`(_ text: String, _ owner: String, _ name: String) {
        let repository = Git.Repository(owner: Git.Hosting.Owner(name: owner), name: name)
        #expect(Git.Repository(text) == repository)
        #expect(Git.Repository("x\(text)".dropFirst()) == repository)
    }

    @Test(arguments: ["owner/name", "Owner/a.b-c", "o/é"])
    func `a repository is written as it is read`(_ text: String) {
        #expect(Git.Repository(text)?.description == text)
    }

    @Test(arguments: ["", "/", "owner", "owner/", "/name", "owner//name", "owner/name/", "host/owner/name"])
    func `text that is not one owner and one name is no repository`(_ text: String) {
        #expect(Git.Repository(text) == nil)
    }
}
