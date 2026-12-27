#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Git
    import Git_Client
    import Path
    import Testing

    #if os(macOS)
        import Darwin
    #else
        import Glibc
    #endif

    private struct Stand: ~Copyable {
        let root: Path::Path
        let answer: Swift.String

        init(answer text: Swift.String = "'%040d\\n' 1") throws {
            let folder = try Path::Path(validating: "/tmp")
            let script = "/tmp/git-allocations-\(getpid())-\(text.utf8.count)"
            let file = try #require(unsafe fopen(script, "w"))
            _ = unsafe fputs("#!/bin/sh\nprintf \(text)\n", file)
            _ = unsafe fclose(file)
            _ = unsafe chmod(script, 0o700)
            root = folder
            answer = script
        }

        deinit {
            _ = unsafe unlink(answer)
        }
    }

    extension Allocations {
        @Test(.timeLimit(.minutes(1)))
        func `switching to a branch holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            let branch: Git.Branch = "a"
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.`switch`(_:at:)", expected: 11) {
                do throws(Git.Client.Error) { try client.`switch`(branch, at: root) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `adding named paths holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            let paths = ["a"]
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.add(_:at:)", expected: 11) {
                do throws(Git.Client.Error) { try client.add(paths, at: root) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `adding every change holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list and starts the child, and reads both of its streams.
            Self.record("Git.Client.add(at:)", expected: 10) {
                do throws(Git.Client.Error) { try client.add(at: root) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `adding ignored paths holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            let files: [Git.Path] = ["a"]
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.add(forcing:at:)", expected: 11) {
                do throws(Git.Client.Error) { try client.add(forcing: files, at: root) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `applying a patch holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.apply(_:at:)", expected: 11) {
                do throws(Git.Client.Error) { try client.apply(root, at: root) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading the current branch holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list and starts the child, and reads both of its streams.
            Self.record("Git.Client.branch(at:)", expected: 10) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.branch(at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `cloning holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list and starts the child, and reads both of its streams.
            Self.record("Git.Client.clone(_:branch:depth:worktree:checkout:to:)", expected: 10) {
                do throws(Git.Client.Error) { try client.clone("a", to: root) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `committing holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let answering = Git.Client(executable: stand.answer)
            // CEILING: The call starts two children, one to commit and one to read the new head, each with its argument list.
            Self.record("Git.Client.commit(message:at:)", expected: 27) {
                do throws(Git.Client.Error) { Benchmark.consume(try answering.commit(message: "a", at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading a file’s history holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            let file: Git.Path = "a"
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.commits(of:at:)", expected: 12) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.commits(of: file, at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading recent commits holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.commits(since:limit:at:)", expected: 12) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.commits(since: nil, limit: 1, at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `setting a configuration value holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.configure(_:_:at:)", expected: 11) {
                do throws(Git.Client.Error) { try client.configure("a", "a", at: root) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `counting a range holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let answering = Git.Client(executable: stand.answer)
            // CEILING: Beside the argument list and the child, git's answer is kept and then read.
            Self.record("Git.Client.count(of:at:)", expected: 14) {
                do throws(Git.Client.Error) { Benchmark.consume(try answering.count(of: "a", at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `discarding the changes holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call starts two children, one to reset and one to clean, each with its argument list.
            Self.record("Git.Client.discard(at:)", expected: 20) {
                do throws(Git.Client.Error) { try client.discard(at: root) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading a reference holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let answering = Git.Client(executable: stand.answer)
            // CEILING: Beside the argument list and the child, git's answer is kept and then read.
            Self.record("Git.Client.head(_: Swift.String, at: Path::Path)", expected: 14) {
                do throws(Git.Client.Error) { Benchmark.consume(try answering.head("HEAD", at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `initializing a repository holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list and starts the child, and reads both of its streams.
            Self.record("Git.Client.initialize(at:worktree:)", expected: 10) {
                do throws(Git.Client.Error) { try client.initialize(at: root, worktree: .created) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `merging holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.merge(_:mode:at:)", expected: 11) {
                do throws(Git.Client.Error) { try client.merge("a", mode: .fast, at: root) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading the parents holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.parents(limit:at:)", expected: 11) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.parents(limit: 1, at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading the staged patch holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list and starts the child, and reads both of its streams.
            Self.record("Git.Client.patch(at:)", expected: 10) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.patch(at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `listing the paths holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list and starts the child, and reads both of its streams.
            Self.record("Git.Client.paths(at:)", expected: 10) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.paths(at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading a remote’s address holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.remote(_:at:)", expected: 11) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.remote("a", at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `adding a remote holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.remote(_:url:at:)", expected: 11) {
                do throws(Git.Client.Error) { try client.remote("a", url: "a", at: root) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `asking for a repository holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list and starts the child, and reads both of its streams.
            Self.record("Git.Client.repository(at:)", expected: 10) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.repository(at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `asking for a shallow history holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list and starts the child, and reads both of its streams.
            Self.record("Git.Client.shallow(at:)", expected: 10) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.shallow(at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `listing the staged paths holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list and starts the child, and reads both of its streams.
            Self.record("Git.Client.staged(at:)", expected: 10) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.staged(at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading the status holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list and starts the child, and reads both of its streams.
            Self.record("Git.Client.status(at:)", expected: 10) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.status(at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading the top folder holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list and starts the child, and reads both of its streams.
            Self.record("Git.Client.top(at:)", expected: 10) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.top(at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `completing a history holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.unshallow(_:at:)", expected: 11) {
                do throws(Git.Client.Error) { try client.unshallow("a", at: root) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading a branch’s upstream holds what starting git takes`() throws {
            let stand = try Stand()
            let root = stand.root
            let client = Git.Client(executable: "/usr/bin/true")
            let branch: Git.Branch = "a"
            // CEILING: The call builds git's argument list from several parts, starts the child and reads its streams.
            Self.record("Git.Client.upstream(_:at:)", expected: 11) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.upstream(branch, at: root)) } catch { Benchmark.consume(error) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading the files of a commit holds what starting git takes and each file`() throws {
            let stand = try Stand(answer: "'blob 1\\0a\\0'")
            let root = stand.root
            let client = Git.Client(executable: stand.answer)
            let commit = try Git.Object.ID("0123456789012345678901234567890123456789")
            let paths: [Git.Path] = ["a"]
            // CEILING: The call builds git's argument list and the names it asks for, starts the child, reads its streams and keeps each file.
            Self.record("Git.Client.contents(of: [Git.Path], at: Git.Object.ID, in: Path::Path)", expected: 31) {
                do throws(Git.Client.Error) { Benchmark.consume(try client.contents(of: paths, at: commit, in: root)) } catch { Benchmark.consume(error) }
            }
        }
    }
#endif
