import Git
import Testing

@Suite
struct `Git.Credential Tests` {
    let credential = Git.Credential(name: "x-access-token", password: "invented-password")

    @Test
    func `a credential's texts leave its password out`() {
        var dumped = ""
        dump(credential, to: &dumped)
        for text in ["\(credential)", credential.debugDescription, "\([credential])", dumped] {
            #expect(!text.contains("invented-password"))
        }
    }
}
