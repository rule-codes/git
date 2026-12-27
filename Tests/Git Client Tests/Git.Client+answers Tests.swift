#if !os(Windows)
    import Cardinal
    import Git
    import Path
    import Process
    import Testing
    import Time

    @testable import Git_Client

    extension `Git.Client Tests` {
        @Suite
        struct Answers {
            static let hash = Swift.String(repeating: "a", count: 40)

            static func error(
                _ format: Swift.String,
                code: Swift.Int = 0,
                from call: (Git.Client, Path::Path, Git.Object.ID) throws(Git.Client.Error) -> Void
            ) throws -> Git.Client.Error? {
                let root = try Git.Fixture.makeRoot()
                defer { Git.Fixture.remove(root) }
                let client = try Git.Fixture.answering(format, code: code, in: root)
                let object = try Git.Object.ID(hash)
                do throws(Git.Client.Error) {
                    try call(client, root, object)
                    return nil
                } catch {
                    return error
                }
            }

            @Test(arguments: [
                ("a", "unterminated Git path record"), (#"a\0b"#, "unterminated Git path record"),
                (#"a\0\0"#, "invalid Git path"), (#"\377\0"#, "invalid Git path"), (#"a\0b\0a\0"#, "duplicate Git path"),
            ])
            func `a list of paths that cannot be read throws, and says why`(_ answer: Swift.String, _ reason: Swift.String) throws {
                #expect(try Self.error(answer) { client, root, _ throws(Git.Client.Error) in _ = try client.paths(at: root) } == .paths(reason))
            }

            @Test
            func `an answer that is no object id is thrown as it came`() throws {
                #expect(try Self.error("main") { client, root, _ throws(Git.Client.Error) in _ = try client.head(at: root) } == .object("main"))
                #expect(try Self.error("main") { client, root, id throws(Git.Client.Error) in _ = try client.tree(of: id, at: root) } == .object("main"))
                #expect(try Self.error("main") { client, root, id throws(Git.Client.Error) in _ = try client.base(of: id, and: id, at: root) } == .object("main"))
                #expect(try Self.error("main") { client, root, id throws(Git.Client.Error) in _ = try client.parent(of: id, at: root) } == .object("main"))
                #expect(try Self.error(Self.hash + " main") { client, root, _ throws(Git.Client.Error) in _ = try client.parents(limit: 1, at: root) } == .object("main"))
            }

            @Test
            func `a log that cannot be read throws what git wrote`() throws {
                #expect(try Self.error(#"main\0a\0b\0001\0c\0"#) { client, root, _ throws(Git.Client.Error) in _ = try client.commits(since: nil, limit: 1, at: root) } == .object("main"))
                #expect(
                    try Self.error(Self.hash + #"\0a\0b\0soon\0c\0"#) { client, root, _ throws(Git.Client.Error) in _ = try client.commits(since: nil, limit: 1, at: root) }
                        == .time("soon")
                )
            }

            @Test
            func `a count that is no number throws`() throws {
                #expect(try Self.error("many") { client, root, _ throws(Git.Client.Error) in _ = try client.count(of: "HEAD", at: root) } == .count("many"))
            }

            @Test
            func `a status that cannot be read throws where it ends`() throws {
                #expect(try Self.error("?") { client, root, _ throws(Git.Client.Error) in _ = try client.status(at: root) } == .status(.syntax(0)))
            }

            @Test
            func `an advertisement that cannot be read throws`() throws {
                let main = try Git.Ref.Name("refs/heads/main")
                #expect(try Self.error("none") { client, _, _ throws(Git.Client.Error) in _ = try client.probe("a", ref: main) } == .advertisement(.syntax(0)))
            }

            @Test(arguments: [
                ("", "no answer for a"), (#"blob 3"#, "no answer for a"), (#"blob\0abc\0"#, "unreadable answer for a: blob"),
                (#"blob x\0abc\0"#, "unreadable answer for a: blob x"), (#"blob 3 4\0abc\0"#, "unreadable answer for a: blob 3 4"),
                (#"blob 3\0abc"#, "unreadable answer for a: blob 3"), (#"blob -1\0abc\0"#, "unreadable answer for a: blob -1"),
            ])
            func `files that cannot be read throw, and the error names the file`(_ answer: Swift.String, _ reason: Swift.String) throws {
                #expect(
                    try Self.error(answer) { client, root, id throws(Git.Client.Error) in _ = try client.contents(of: ["a"], at: id, in: root) }
                        == .paths(reason)
                )
            }

            @Test
            func `a git that ends in another way throws what it was asked and what it wrote`() throws {
                let main = try Git.Ref.Name("refs/heads/main")
                func command(_ arguments: [Swift.String]) -> Git.Client.Error {
                    .command(arguments: arguments, termination: .exited(code: 3), stdout: Array("said".utf8), stderr: [])
                }
                #expect(
                    try Self.error("said", code: 3) { client, _, _ throws(Git.Client.Error) in _ = try client.probe("a", ref: main) }
                        == command(["ls-remote", "--refs", "--exit-code", "a", "refs/heads/main"])
                )
                #expect(
                    try Self.error("said", code: 3) { client, root, id throws(Git.Client.Error) in _ = try client.contains(commit: id, at: root) }
                        == command(["cat-file", "-e", Self.hash + "^{commit}"])
                )
                #expect(
                    try Self.error("said", code: 3) { client, root, id throws(Git.Client.Error) in _ = try client.ancestor(id, of: id, at: root) }
                        == command(["merge-base", "--is-ancestor", Self.hash, Self.hash])
                )
                #expect(
                    try Self.error("said", code: 3) { client, root, id throws(Git.Client.Error) in _ = try client.base(of: id, and: id, at: root) }
                        == command(["merge-base", Self.hash, Self.hash])
                )
                #expect(
                    try Self.error("said", code: 3) { client, root, id throws(Git.Client.Error) in _ = try client.contents(of: ["a"], at: id, in: root) }
                        == command(["cat-file", "--batch=%(objecttype) %(objectsize)", "-Z"])
                )
            }

            @Test
            func `white space around an answer is no part of it`() throws {
                let root = try Git.Fixture.makeRoot()
                defer { Git.Fixture.remove(root) }
                #expect(try Git.Fixture.answering(#" \t\r\na b\t \r\n"#, in: root).top(at: root) == "a b")
                #expect(try Git.Fixture.answering(#" \n "#, in: root).top(at: root).isEmpty)
            }
        }
    }
#endif
