#if Pack
    import Byte
    import Git
    import Git_Pack
    import Testing

    @Suite
    struct `Git.Pack.Scanner Tests` {
        private typealias Fixture = Git.Pack.Fixture
        private typealias Laws = Git.Pack.Laws

        @Test(arguments: [Git.Pack.Fixture.offsets, Git.Pack.Fixture.names], [1, 7, 64, 100_000])
        func `a pack in portions of any size gives the same objects`(_ bytes: [Byte], _ portion: Int) throws {
            #expect(try Laws.isStreamed(bytes, portion: portion, memory: 67_108_864))
        }

        @Test
        func `an object larger than one portion is read`() throws {
            let noise = [Byte](bitPatterns: (0..<300_000).map { UInt8(truncatingIfNeeded: ($0 &* 2_654_435_761) >> 13) })
            let bytes = Fixture.pack([Fixture.part(3, noise), Fixture.part(3, [Byte](repeating: noise[0], count: 300_000))])
            #expect(try Laws.entries(of: bytes, portion: 1_000).map(\.size) == [300_000, 300_000])
            #expect(try Laws.isStreamed(bytes, portion: 70_000, memory: 0))
        }

        @Test
        func `a stream that ends early is refused`() {
            for end in Fixture.names.indices {
                #expect(throws: Git.Pack.Error.self) { try Laws.entries(of: Array(Fixture.names[..<end])) }
            }
            #expect(throws: Git.Pack.Error.truncated(186)) { try Laws.entries(of: Array(Fixture.names[..<250])) }
        }

        @Test
        func `a refused stream stays refused`() throws {
            var scanner = Git.Pack.Scanner()
            let wrong = Fixture.sealed([Byte](utf8: "KCAP00000000"))
            #expect(throws: Git.Pack.Error.signature) { try scanner.update(wrong) }
            #expect(throws: Git.Pack.Error.signature) { try scanner.update(Fixture.names) }
            let refused = scanner
            #expect(throws: Git.Pack.Error.signature) { _ = try refused.finish() }
        }
    }
#endif
