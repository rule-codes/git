import Git
import Testing

@testable import Git_Client

@Suite
struct `Git.Client.Configuration Tests` {
    @Test(arguments: [
        (#"a\tb"#, "a\tb"), (#"a\nb"#, "a\nb"), (#"a\bb"#, "a\u{8}b"), (#"a\"b"#, "a\"b"), (#"a\\b"#, #"a\b"#),
        ("a\\\nb", "ab"), ("a\\\r\nb", "ab"), (#"a\"#, "a"),
        ("a  b\t ", "a  b"), ("a b c", "a b c"), ("a # b", "a"), ("a;b", "a"), (#"" a #;" b"#, " a #; b"),
        ("", ""), ("\t a", "a"), ("a\nurl = b", "a"),
    ])
    func `a value is read as git reads it`(_ text: Swift.String, _ value: Swift.String) {
        #expect(Git.Client.origin(configuration: "[remote \"origin\"]\nurl =" + text) == value)
    }

    @Test(arguments: [
        "[remote \"origin\"]url=a",
        "[remote \t\"origin\"]\n\turl \t= a",
        "[remote.origin]\nurl = a",
        "[REMOTE \"origin\"]\nURL = a",
        "[remote \"ori\\gin\"]\nurl = a",
        "[remote \"origin\"]\nurl\nurl = a",
        "[remote \"origin\"]\nurl-2 = b\nurl = a",
        "[remote \"origin\"]\n= b\nurl = a",
        "[remote \"origin\"]\n?? url = b\nurl = a",
        "[remote \"origin\"]\n;url = b\n#url = b\nurl = a",
        "[core]\nurl = b\n[remote \"origin\"]\nurl = a",
    ])
    func `the url of origin is found in every form git takes`(_ text: Swift.String) {
        #expect(Git.Client.origin(configuration: text) == "a")
    }

    @Test(arguments: [
        "", "url = a", "[remote]\nurl = a", "[origin]\nurl = a", "[remote.other]\nurl = a", "[other \"origin\"]\nurl = a",
        "[remote \"origin\"\nurl = a", "[remote \"origin\nurl = a", "[remote \"origin", "[remote", "[",
        "[core [remote.origin]\nurl = a", "[core]\nname = b # [remote.origin]\nurl = a",
        "[remote \"origin\"]\nurl", "[remote \"origin\"]\n[core]\nurl = a", "[remote \"origin\"]\npushurl = a",
    ])
    func `a text without a url of origin gives none`(_ text: Swift.String) {
        #expect(Git.Client.origin(configuration: text) == nil)
    }
}
