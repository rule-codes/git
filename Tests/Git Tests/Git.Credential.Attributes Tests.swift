import Git
import Testing

@Suite
struct `Git.Credential.Attributes Tests` {
    typealias Key = Git.Credential.Attribute.Key

    @Test
    func `what is written is read back as the same value`() throws {
        var attributes = Git.Credential.Attributes()
        try attributes.append("https", for: .protocol)
        try attributes.append("example.invalid:8443", for: .host)
        try attributes.append("owner/name.git", for: .path)
        try attributes.append("x-access-token", for: .username)
        try attributes.append("invented=password with spaces ", for: .password)
        try attributes.append("", for: .username)
        #expect(
            attributes.text
                == "protocol=https\nhost=example.invalid:8443\npath=owner/name.git\nusername=x-access-token\npassword=invented=password with spaces \nusername=\n\n"
        )
        #expect(try Git.Credential.Attributes(parsing: attributes.text) == attributes)
        #expect(try Git.Credential.Attributes(parsing: Git.Credential.Attributes().text) == .init())
    }

    @Test
    func `lines are read up to an empty line or the end`() throws {
        let ended = try Git.Credential.Attributes(parsing: "protocol=https\nhost=example.invalid\n\nusername=after\n")
        #expect(ended[.protocol] == "https")
        #expect(ended[.host] == "example.invalid")
        #expect(ended[.path] == nil)
        #expect(ended[.username] == nil)
        #expect(try Git.Credential.Attributes(parsing: "host=a")[.host] == "a")
        #expect(try Git.Credential.Attributes(parsing: "host=a\nhost=b\n")[.host] == "b")
    }

    @Test
    func `a key the type does not know is kept`() throws {
        let text = "capability[]=authtype\nwwwauth[]=Basic\nwwwauth[]=Bearer\nunknown=a=b\n\n"
        let attributes = try Git.Credential.Attributes(parsing: text)
        #expect(attributes.text == text)
        #expect(attributes[try Key("unknown")] == "a=b")
        #expect(attributes.values(for: try Key("wwwauth[]")) == ["Basic", "Bearer"])
        #expect(try Git.Credential.Attributes(parsing: "a[]=1\na[]=\na[]=2\n").values(for: try Key("a[]")) == ["2"])
    }

    @Test(arguments: ["a\nhost=b", "a\r", "a\0"])
    func `a value with a newline, a return or a NUL is refused`(value: Swift.String) {
        #expect(throws: Git.Credential.Attributes.Error.value(key: .password)) {
            try Git.Credential.Attribute(key: .password, value: value)
        }
    }

    @Test(arguments: ["", "a=b", "a\nb"])
    func `a key that would not be read back is refused`(key: Swift.String) {
        #expect(throws: Git.Credential.Attributes.Error.key(key)) {
            try Key(key)
        }
    }

    @Test
    func `a line without a key and an equals sign is refused`() {
        #expect(throws: Git.Credential.Attributes.Error.line) {
            try Git.Credential.Attributes(parsing: "host\n")
        }
        #expect(throws: Git.Credential.Attributes.Error.key("")) {
            try Git.Credential.Attributes(parsing: "=a\n")
        }
    }

    @Test
    func `the texts of the attributes leave the secrets out`() throws {
        let attributes = try Git.Credential.Attributes(
            parsing: "username=someone\npassword=invented-password\noauth_refresh_token=invented-token\ncredential=invented-bearer\n"
        )
        var dumped = ""
        dump(attributes, to: &dumped)
        dump(attributes.all, to: &dumped)
        for text in ["\(attributes)", attributes.debugDescription, "\([attributes])", "\(attributes.all)", dumped] {
            #expect(!text.contains("invented"))
            #expect(text.contains("someone"))
        }
    }

    @Test
    func `the operations have git's names`() {
        #expect(Git.Credential.Operation.allCases.map(\.rawValue) == ["get", "store", "erase"])
    }

    @Test
    func `a raw value makes a key only where it would be read back`() {
        #expect(Key(rawValue: "wwwauth[]")?.rawValue == "wwwauth[]")
        #expect(Key(rawValue: "a=b") == nil)
    }
}
