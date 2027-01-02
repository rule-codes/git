#if Pack
    import Byte
    import Cardinal
    import Git
    import Ordinal
    import Standard_Library_Extensions

    extension Git.Pack {
        struct Table {
            private(set) var starts: [Int] = []
            private(set) var lengths: [UInt16] = []
            private(set) var sizes: [Int] = []
            private(set) var kinds: [Git.Object.Kind?] = []
            private(set) var waiting: [Wait] = []
            private(set) var bases: [UInt32] = []
            private(set) var names: [Name] = []
            private var end = 0
        }
    }

    extension Git.Pack.Table {
        static let unknown = UInt32.max

        var count: Int { starts.count }

        mutating func append(_ header: Git.Pack.Header, at start: Int) throws(Git.Pack.Error) {
            var kind: Git.Object.Kind?
            var base = Self.unknown
            switch header.form {
            case .whole(let whole): kind = whole

            case .offset(let position):
                guard let place = place(at: Int(bitPattern: position)) else { throw .base(Ordinal(UInt(bitPattern: start))) }
                base = UInt32(place)

            case .name(let id):
                guard let name = Git.Pack.Name(id) else { throw .base(Ordinal(UInt(bitPattern: start))) }
                waiting.append(Wait(name: name, place: UInt32(count)))
            }
            starts.append(start)
            lengths.append(UInt16(Int(clamping: header.length)))
            sizes.append(Int(clamping: header.size))
            kinds.append(kind)
            bases.append(base)
            names.append(.zero)
        }

        mutating func close(at end: Int) {
            self.end = end
            waiting.sort()
        }

        mutating func name(_ name: Git.Pack.Name) { names[names.endIndex - 1] = name }

        mutating func name(_ place: Int, _ name: Git.Pack.Name) { names[place] = name }

        mutating func base(_ place: Int, _ base: Int) { bases[place] = UInt32(base) }

        func position(_ place: Int) -> Ordinal { Ordinal(UInt(bitPattern: starts[place])) }

        func range(_ place: Int) -> Range<Int> {
            starts[place]..<(place + 1 < count ? starts[place + 1] : end)
        }

        func content(_ place: Int, in bytes: ArraySlice<Byte>) throws(Git.Pack.Error) -> [Byte] {
            guard bytes.count == range(place).count else { throw .truncated(position(place)) }
            return try Git.Pack.Inflation.content(
                of: bytes.dropFirst(Int(lengths[place])),
                size: sizes[place],
                at: position(place)
            )
        }

        private func place(at start: Int) -> Int? {
            let place = starts.index(partitioning: { $0 >= start })
            return place < count && starts[place] == start ? place : nil
        }
    }
#endif
