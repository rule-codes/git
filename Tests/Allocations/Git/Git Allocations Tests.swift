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
        func `a list of credential attributes' mirror holds its children`() {
            let attributes = Git.Credential.Attributes()
            // CEILING: The mirror boxes the list and keeps it among its children.
            Self.record("Git.Credential.Attributes.customMirror", expected: 4) {
                Benchmark.consume(attributes.customMirror)
            }
        }

        @Test
        func `appending an attribute holds it in the list`() {
            let attributes = Git.Credential.Attributes()
            // CEILING: The list keeps the appended attribute.
            Self.record("Git.Credential.Attributes.append(_:for:)", expected: 1) {
                var copy = attributes
                do throws(Git.Credential.Attributes.Error) {
                    try copy.append("a", for: .protocol)
                } catch {
                    Benchmark.consume(error)
                }
                Benchmark.consume(copy)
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
