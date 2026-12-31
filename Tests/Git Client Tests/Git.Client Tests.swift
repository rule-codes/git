import Cardinal
import Git
import Path
import Process
import Testing

@testable import Git_Client

enum `Git.Client Tests` {}

extension `Git.Client Tests` {
    @Suite
    struct Test {
        @Test
        func `repository state and status use typed operations`() throws {
            let root = try Git.Fixture.makeRoot()

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: root, worktree: .created)

            #expect(try client.repository(at: root))
            #expect(try client.status(at: root).isEmpty)

            let top = try client.top(at: root)

            let sentinel = Git.Fixture.unique("Sentinel-", ".txt")
            try Git.Fixture.write("sentinel\n", to: try Git.Fixture.path(root, sentinel))
            #expect(Git.Fixture.exists(try Path::Path(validating: "\(top)/\(sentinel)")))
        }

        @Test
        func `isolated fetch compares refs without changing source metadata`() throws {
            let root = try Git.Fixture.makeRoot()
            let source = try Git.Fixture.path(root, "source.git")
            let probe = try Git.Fixture.path(root, "probe.git")

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: source, worktree: .omitted)
            try client.initialize(at: probe, worktree: .omitted)

            let ref = try Git.Ref.Name("refs/heads/main")
            let destination = try Git.Ref.Name("refs/probe/local")
            let started = ContinuousClock.now
            var failure: Git.Client.Error?
            do throws(Git.Client.Error) {
                try client.fetch(source.string, ref: ref, into: destination, at: probe)
            } catch {
                failure = error
            }
            let elapsed = ContinuousClock.now - started
            #expect(elapsed < .seconds(10), "fetch took \(elapsed)")
            guard case .command(_, let termination, _, let stderr) = try #require(failure) else {
                Issue.record("expected a git command failure, got \(Swift.String(describing: failure))")
                return
            }
            #expect(termination == .exited(code: 128), "git ended with \(termination)")
            let diagnostics = Swift.String(decoding: stderr, as: UTF8.self)
            #expect(
                diagnostics.contains("couldn't find remote ref refs/heads/main"),
                "unexpected git stderr: \(diagnostics)"
            )
        }

        @Test
        func `probing a ref the remote lacks throws missing`() throws {
            let root = try Git.Fixture.makeRoot()
            let source = try Git.Fixture.path(root, "source.git")

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: source, worktree: .omitted)

            let ref = try Git.Ref.Name("refs/heads/main")
            #expect(throws: Git.Client.Error.missing(ref)) {
                try client.probe(source.string, ref: ref)
            }
        }

        @Test
        func `a remote that holds only a longer ref with that ending lacks the ref`() throws {
            let root = try Git.Fixture.makeRoot()
            let source = try Git.Fixture.path(root, "source")
            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: source, worktree: .created)
            try client.configure("user.email", "workspace@swift.institute", at: source)
            try client.configure("user.name", "Workspace Tests", at: source)
            try Git.Fixture.write("first\n", to: try Git.Fixture.path(source, "Fixture.txt"))
            try client.add(at: source)
            _ = try client.commit(message: "first", at: source)
            try command(client, ["update-ref", "refs/tags/refs/notes/main", "HEAD"], at: source)

            let ref = try Git.Ref.Name("refs/notes/main")
            #expect(throws: Git.Client.Error.missing(ref)) {
                try client.probe(source.string, ref: ref)
            }
        }

        @Test
        func `a folder is a repository or is not, and a git that cannot be started says neither`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            #expect(try !client.repository(at: root))
            let absent = Git.Client(executable: try Git.Fixture.path(root, "absent").string)
            #expect(throws: Git.Client.Error.self) { try absent.repository(at: root) }
            try client.initialize(at: root, worktree: .created)
            #expect(try client.repository(at: root))
        }

        @Test
        func `a later commit is no ancestor of an earlier one`() throws {
            let root = try Git.Fixture.makeRoot()
            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: root, worktree: .created)
            try client.configure("user.email", "workspace@swift.institute", at: root)
            try client.configure("user.name", "Workspace Tests", at: root)
            let file = try Git.Fixture.path(root, "Fixture.txt")
            try Git.Fixture.write("first\n", to: file)
            try client.add(at: root)
            let first = try client.commit(message: "first", at: root)
            try Git.Fixture.write("second\n", to: file)
            try client.add(at: root)
            let second = try client.commit(message: "second", at: root)
            #expect(try !client.ancestor(second, of: first, at: root))
        }

        @Test
        func `a program that is not installed is looked for where git usually is`() {
            #expect(Git.Client.executable(named: "git-that-nobody-installs") == Git.Client.conventionalPath)
            #expect(Git.Client.executable(named: "git") == Git.Client.installed)
        }

        @Test
        func `isolated clone proves ancestry and exact object fetch`() throws {
            let root = try Git.Fixture.makeRoot()
            let source = try Git.Fixture.path(root, "source")
            let remote = try Git.Fixture.path(root, "remote.git")
            let probe = try Git.Fixture.path(root, "probe.git")

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: source, worktree: .created)
            try command(client, ["config", "user.email", "workspace@swift.institute"], at: source)
            try command(client, ["config", "user.name", "Workspace Tests"], at: source)
            try command(client, ["branch", "-M", "main"], at: source)

            let fixture = try Git.Fixture.path(source, "Fixture.txt")
            try Git.Fixture.write("first\n", to: fixture)
            try command(client, ["add", "Fixture.txt"], at: source)
            try command(client, ["commit", "-m", "first"], at: source)
            let first = try client.head(at: source)

            try Git.Fixture.write("second\n", to: fixture)
            try command(client, ["add", "Fixture.txt"], at: source)
            try command(client, ["commit", "-m", "second"], at: source)
            let second = try client.head(at: source)

            try client.clone(source.string, branch: "main", worktree: .omitted, to: remote)
            #expect(try client.ancestor(first, of: second, at: remote))
            #expect(!Git.Fixture.exists(try Git.Fixture.path(remote, ".git")))

            try client.initialize(at: probe, worktree: .omitted)
            let destination = try Git.Ref.Name("refs/probe/main")
            try client.fetch(remote.string, object: second, into: destination, at: probe)
            #expect(try client.head(destination, at: probe) == second)
        }

        @Test
        func `exact object primitives answer from the store, not from refs`() throws {
            let root = try Git.Fixture.makeRoot()
            let source = try Git.Fixture.path(root, "source")
            let clone = try Git.Fixture.path(root, "clone")

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: source, worktree: .created)
            try command(client, ["config", "user.email", "workspace@swift.institute"], at: source)
            try command(client, ["config", "user.name", "Workspace Tests"], at: source)
            try command(client, ["branch", "-M", "main"], at: source)

            let fixture = try Git.Fixture.path(source, "Fixture.txt")
            try Git.Fixture.write("first\n", to: fixture)
            try command(client, ["add", "Fixture.txt"], at: source)
            try command(client, ["commit", "-m", "first"], at: source)
            let first = try client.head(at: source)

            try Git.Fixture.write("second\n", to: fixture)
            try command(client, ["add", "Fixture.txt"], at: source)
            try command(client, ["commit", "-m", "second"], at: source)
            let second = try client.head(at: source)

            #expect(try client.contains(commit: first, at: source))
            #expect(try client.contains(commit: second, at: source))
            let absent = try #require(
                Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))
            )
            #expect(try !client.contains(commit: absent, at: source))

            let firstTree = try client.tree(of: first, at: source)
            let secondTree = try client.tree(of: second, at: source)
            #expect(firstTree != secondTree)

            try client.clone(source.string, branch: "main", checkout: .skipped, to: clone)
            #expect(!Git.Fixture.exists(try Git.Fixture.path(clone, "Fixture.txt")))
            try client.checkout(detached: first, at: clone)
            #expect(try client.head(at: clone) == first)
            #expect(try client.tree(of: first, at: clone) == firstTree)
            #expect(try client.status(at: clone).isEmpty)
            #expect(
                try Git.Fixture.read(try Git.Fixture.path(clone, "Fixture.txt")) == "first\n"
            )

            try Git.Fixture.write("third\n", to: fixture)
            try command(client, ["add", "Fixture.txt"], at: source)
            try command(client, ["commit", "-m", "third"], at: source)
            #expect(try client.head(at: clone) == first)
        }

        @Test
        func `add and commit record exactly the staged paths`() throws {
            let root = try Git.Fixture.makeRoot()
            let source = try Git.Fixture.path(root, "source")

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: source, worktree: .created)
            try command(client, ["config", "user.email", "workspace@swift.institute"], at: source)
            try command(client, ["config", "user.name", "Workspace Tests"], at: source)

            try Git.Fixture.write("staged\n", to: try Git.Fixture.path(source, "Staged.txt"))
            try Git.Fixture.write("left\n", to: try Git.Fixture.path(source, "Left.txt"))
            try client.add(["Staged.txt"], at: source)
            let first = try client.commit(message: "first", at: source)
            #expect(try client.head(at: source) == first)
            #expect(try client.count(of: "HEAD", at: source) == 1)

            let remaining = try client.status(at: source)
            #expect(remaining.count == 1, "only the unstaged file remains: \(remaining)")

            try Git.Fixture.write("staged again\n", to: try Git.Fixture.path(source, "Staged.txt"))
            try client.add(["Staged.txt"], at: source)
            let second = try client.commit(message: "second", at: source)
            #expect(second != first)
            #expect(try client.ancestor(first, of: second, at: source))
        }

        @Test
        func `adding all stages new and removed files, and the patch and the staged paths say what changed`() throws {
            let root = try Git.Fixture.makeRoot()
            let source = try Git.Fixture.path(root, "source")

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: source, worktree: .created)
            try command(client, ["config", "user.email", "workspace@swift.institute"], at: source)
            try command(client, ["config", "user.name", "Workspace Tests"], at: source)
            try Git.Fixture.write("kept\n", to: try Git.Fixture.path(source, "Kept.txt"))
            try Git.Fixture.write("gone\n", to: try Git.Fixture.path(source, "Gone.txt"))
            try client.add(at: source)
            _ = try client.commit(message: "first", at: source)

            try client.add(at: source)
            #expect(try client.patch(at: source).isEmpty)
            #expect(try client.staged(at: source).isEmpty)

            try command(client, ["rm", "-q", "Gone.txt"], at: source)
            try Git.Fixture.write("kept, changed\n", to: try Git.Fixture.path(source, "Kept.txt"))
            try Git.Fixture.write("new\n", to: try Git.Fixture.path(source, "New.txt"))
            try client.add(at: source)
            #expect(try client.staged(at: source) == ["Gone.txt", "Kept.txt", "New.txt"])
            let patch = Swift.String(decoding: try client.patch(at: source), as: UTF8.self)
            #expect(patch.contains("+kept, changed"))
            #expect(patch.contains("deleted file mode"))
            #expect(patch.contains("new file mode"))

            try client.remote("origin", url: "https://example.com/owner/name", at: source)
            #expect(try client.remote("origin", at: source) == "https://example.com/owner/name")
        }

        @Test
        func `a depth clone over a transport remote truncates history`() throws {
            let root = try Git.Fixture.makeRoot()
            let source = try Git.Fixture.path(root, "source")
            let full = try Git.Fixture.path(root, "full")
            let shallow = try Git.Fixture.path(root, "shallow")

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: source, worktree: .created)
            try command(client, ["config", "user.email", "workspace@swift.institute"], at: source)
            try command(client, ["config", "user.name", "Workspace Tests"], at: source)
            let fixture = try Git.Fixture.path(source, "Fixture.txt")
            for revision in ["first", "second", "third"] {
                try Git.Fixture.write("\(revision)\n", to: fixture)
                try client.add(["Fixture.txt"], at: source)
                _ = try client.commit(message: revision, at: source)
            }
            let head = try client.head(at: source)

            try client.clone("file://\(source)", to: full)
            #expect(try client.count(of: "HEAD", at: full) == 3)

            try client.clone("file://\(source)", depth: .one, to: shallow)
            #expect(try client.head(at: shallow) == head)
            #expect(try client.count(of: "HEAD", at: shallow) == 1)
            #expect(try Git.Fixture.read(try Git.Fixture.path(shallow, "Fixture.txt")) == "third\n")
        }

        @Test
        func `a depth fetch of one commit takes that commit alone, and a branch can point at it`() throws {
            let root = try Git.Fixture.makeRoot()
            let source = try Git.Fixture.path(root, "source")
            let target = try Git.Fixture.path(root, "target")

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: source, worktree: .created)
            try command(client, ["config", "user.email", "workspace@swift.institute"], at: source)
            try command(client, ["config", "user.name", "Workspace Tests"], at: source)
            let fixture = try Git.Fixture.path(source, "Fixture.txt")
            var commits: [Git.Object.ID] = []
            for revision in ["first", "second", "third"] {
                try Git.Fixture.write("\(revision)\n", to: fixture)
                try client.add(["Fixture.txt"], at: source)
                commits.append(try client.commit(message: revision, at: source))
            }

            try client.initialize(at: target, worktree: .created)
            try client.fetch("file://\(source)", object: commits[1], into: try Git.Ref.Name("refs/remotes/origin/main"), depth: .one, at: target)
            try client.checkout(detached: commits[1], at: target)
            try client.branch("main", at: commits[1], in: target)
            #expect(try client.head(at: target) == commits[1])
            #expect(try client.head("main", at: target) == commits[1])
            #expect(try client.count(of: "HEAD", at: target) == 1)
            #expect(try Git.Fixture.read(try Git.Fixture.path(target, "Fixture.txt")) == "second\n")
        }

        @Test
        func `git ignores a path its rules name and admits another`() throws {
            let root = try Git.Fixture.makeRoot()

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: root, worktree: .created)
            try Git.Fixture.write("*.log\n", to: try Git.Fixture.path(root, ".gitignore"))

            #expect(try client.ignored(try Path::Path(validating: "run.log"), at: root, timeout: .seconds(30)))
            #expect(try !client.ignored(try Git.Fixture.path(root, "run.txt"), at: root, timeout: .seconds(30)))
        }

        @Test
        func `git tracks a path its index holds and no other`() throws {
            let root = try Git.Fixture.makeRoot()

            defer { Git.Fixture.remove(root) }

            let client = Git.Client()
            try client.initialize(at: root, worktree: .created)
            try Git.Fixture.write("added\n", to: try Git.Fixture.path(root, "added.txt"))
            try Git.Fixture.write("left\n", to: try Git.Fixture.path(root, "left.txt"))
            try client.add(["added.txt"], at: root)

            #expect(try client.tracked(try Path::Path(validating: "added.txt"), at: root, timeout: .seconds(30)))
            #expect(try !client.tracked(try Git.Fixture.path(root, "left.txt"), at: root, timeout: .seconds(30)))
            #expect(try !client.tracked(try Path::Path(validating: "*.txt"), at: root, timeout: .seconds(30)))
        }

        @Test
        func `asking outside a repository whether git tracks a path throws`() throws {
            let root = try Git.Fixture.makeRoot()

            defer { Git.Fixture.remove(root) }

            #expect(throws: Git.Client.Error.self) {
                try Git.Client().tracked(try Path::Path(validating: "added.txt"), at: root, timeout: .seconds(30))
            }
        }

        @Test
        func `asking outside a repository whether git ignores a path throws`() throws {
            let root = try Git.Fixture.makeRoot()

            defer { Git.Fixture.remove(root) }

            #expect(throws: Git.Client.Error.self) {
                try Git.Client().ignored(try Path::Path(validating: "run.log"), at: root, timeout: .seconds(30))
            }
        }

        @Test
        func `asking a git that cannot be started throws execution`() throws {
            let root = try Git.Fixture.makeRoot()

            defer { Git.Fixture.remove(root) }

            let client = Git.Client(executable: try Git.Fixture.path(root, "absent").string)
            let error = #expect(throws: Git.Client.Error.self) {
                try client.ignored(try Path::Path(validating: "run.log"), at: root, timeout: .seconds(30))
            }
            guard case .execution = error else {
                Issue.record("expected an execution failure, got \(Swift.String(describing: error))")
                return
            }
        }

        #if !os(Windows)
            @Test
            func `a git that does not answer within the timeout is ended`() throws {
                let root = try Git.Fixture.makeRoot()

                defer { Git.Fixture.remove(root) }

                let script = try Git.Fixture.path(root, "git")
                try Git.Fixture.write("#!/bin/sh\nexec sleep 600\n", to: script)
                try Git.Fixture.executable(script)

                let client = Git.Client(executable: script.string)
                let error = #expect(throws: Git.Client.Error.self) {
                    try client.ignored(try Path::Path(validating: "run.log"), at: root, timeout: .milliseconds(200))
                }
                guard case .execution = error else {
                    Issue.record("expected an execution failure, got \(Swift.String(describing: error))")
                    return
                }
            }
        #endif
    }
}

private func command(
    _ client: Git.Client,
    _ arguments: [Swift.String],
    at directory: Path::Path
) throws(Git.Client.Error) {
    _ = try client.bytes(arguments, at: directory)
}
