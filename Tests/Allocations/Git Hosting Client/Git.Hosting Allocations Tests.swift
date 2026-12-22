#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Git
    import Git_Hosting
    import Git_Hosting_Client
    import Testing

    extension Allocations {
        @Test
        func `the checkouts hold their two answers`() {
            Self.record("Git.Hosting.checkouts(client:)", expected: 2) {
                Benchmark.consume(Git.Hosting.checkouts())
            }
        }
    }
#endif
