#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Git
    import Testing

    extension Allocations {
        @Test
        func `a credential's mirror holds its children`() {
            let credential = Git.Credential(name: "a", password: "a")
            Self.record("Git.Credential.customMirror", expected: 4) {
                Benchmark.consume(credential.customMirror)
            }
        }

        @Test
        func `a remote-tracking name holds its text`() {
            Self.record("Git.Ref.Name.remote(_:branch:)", expected: 1) {
                do throws(Git.Ref.Name.Error) {
                    Benchmark.consume(try Git.Ref.Name.remote("origin", branch: "main"))
                } catch {
                    Benchmark.consume(error)
                }
            }
        }
    }
#endif
