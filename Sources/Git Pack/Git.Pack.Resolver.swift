#if Pack
    public import Byte
    public import Cardinal
    public import Git
    public import NIST_FIPS_180
    import Ordinal
    import Standard_Library_Extensions

    extension Git.Pack {
        public struct Resolver {
            public let checksum: NIST.FIPS.`180`.Digest

            private(set) var table: Table
            private let memory: Int
            private let limit: Int
            private let offsets: [UInt32]
            private var outside: [Int: Name] = [:]
            private var stack: [Frame] = []
            private var held = 0
            private var place = 0
            private var wait = 0
            private var asked: Name?
            private var build: Build?
            private var found: Entry?

            init(_ table: Table, checksum: NIST.FIPS.`180`.Digest, memory: Cardinal, limit: Int) {
                self.table = table
                self.checksum = checksum
                self.memory = Int(clamping: memory)
                self.limit = limit
                var offsets: [UInt32] = []
                offsets.reserveCapacity(table.count)
                for place in table.bases.indices where table.bases[place] != Table.unknown { offsets.append(UInt32(place)) }
                offsets.sort { (table.bases[Int($0)], $0) < (table.bases[Int($1)], $1) }
                self.offsets = offsets
            }
        }
    }

    extension Git.Pack.Resolver {
        public var count: Cardinal { Cardinal(UInt(bitPattern: table.count)) }

        public mutating func next() throws(Git.Pack.Error) -> Step? {
            while true {
                if let entry = found {
                    found = nil
                    return .object(entry)
                }
                if let asked { return .base(Git.Object.ID(asked)) }
                if let build {
                    if build.content == nil, let outside = build.outside { return .base(Git.Object.ID(outside)) }
                    if let place = build.places.last { return .read(positions(of: place)) }
                }
                if !stack.isEmpty {
                    descend()
                } else if place < table.count {
                    enter(place)
                    place += 1
                } else if wait < table.waiting.count {
                    ask()
                } else {
                    try check()
                    return nil
                }
            }
        }

        public mutating func give(_ bytes: [Byte]) throws(Git.Pack.Error) { try give(bytes[...]) }

        mutating func give(_ bytes: ArraySlice<Byte>) throws(Git.Pack.Error) {
            guard let place = build?.places.last else { return }
            var content = try table.content(place, in: bytes)
            if let base = build?.content {
                content = try Git.Pack.Delta.content(of: content, over: base, limit: limit, at: table.position(place))
            }
            build?.places.removeLast()
            build?.content = content
            finish()
        }

        public mutating func give(base content: [Byte], kind: Git.Object.Kind) throws(Git.Pack.Error) {
            guard let name = asked ?? build?.outside else { return }
            let id = Git.Object.ID(name)
            guard Git.Object.ID(of: content, kind: kind) == id else { throw .name(id) }
            if asked == nil {
                build?.content = content
                finish()
            } else {
                asked = nil
                push(nil, name: name, kind: kind, content: content)
            }
        }

        public mutating func lack() throws(Git.Pack.Error) {
            if asked == nil, let name = build?.outside { throw .missing([Git.Object.ID(name)]) }
            asked = nil
        }
    }

    extension Git.Pack.Resolver {
        private func positions(of place: Int) -> Range<Ordinal> {
            let range = table.range(place)
            return Ordinal(UInt(bitPattern: range.lowerBound))..<Ordinal(UInt(bitPattern: range.upperBound))
        }

        private func isWaiting(_ place: Int) -> Bool {
            table.bases[place] == Git.Pack.Table.unknown && outside[place] == nil
        }

        private mutating func enter(_ place: Int) {
            guard let kind = table.kinds[place] else { return }
            found(place, name: table.names[place], kind: kind, size: table.sizes[place], base: nil)
            push(place, name: table.names[place], kind: kind, content: nil)
        }

        private mutating func found(_ place: Int, name: Git.Pack.Name, kind: Git.Object.Kind, size: Int, base: Git.Pack.Name?) {
            found = Git.Pack.Entry(
                id: Git.Object.ID(name),
                kind: kind,
                position: table.position(place),
                size: Cardinal(UInt(bitPattern: size)),
                base: base.map { Git.Object.ID($0) }
            )
        }

        private mutating func push(_ place: Int?, name: Git.Pack.Name, kind: Git.Object.Kind, content: [Byte]?) {
            var followers = 0..<0
            if let place {
                let start = offsets.index(partitioning: { Int(table.bases[Int($0)]) >= place })
                let end = offsets[start...].index(partitioning: { Int(table.bases[Int($0)]) > place })
                followers = start..<end
            }
            let frame = Frame(
                place: place,
                name: name,
                kind: kind,
                content: content,
                offsets: followers,
                names: claim(name, for: place)
            )
            guard !frame.isEmpty else { return }
            stack.append(frame)
            held += content?.count ?? 0
            shrink()
        }

        private mutating func claim(_ name: Git.Pack.Name, for base: Int?) -> Range<Int> {
            let start = table.waiting.index(partitioning: { $0.name >= name })
            guard start < table.waiting.count, table.waiting[start].name == name, isWaiting(Int(table.waiting[start].place)) else {
                return 0..<0
            }
            let end = table.waiting[start...].index(partitioning: { $0.name > name })
            for wait in table.waiting[start..<end] {
                if let base { table.base(Int(wait.place), base) } else { outside[Int(wait.place)] = name }
            }
            return start..<end
        }

        private mutating func shrink() {
            for index in stack.indices.dropLast() {
                guard held > memory else { return }
                held -= stack[index].content?.count ?? 0
                stack[index].content = nil
            }
        }

        private mutating func descend() {
            guard var frame = stack.popLast() else { return }
            guard let content = frame.content else {
                stack.append(frame)
                build = rebuild(frame)
                return
            }
            let child: Int
            if let next = frame.offsets.popFirst() {
                child = Int(offsets[next])
            } else if let next = frame.names.popFirst() {
                child = Int(table.waiting[next].place)
            } else {
                return
            }
            if frame.isEmpty { held -= content.count } else { stack.append(frame) }
            build = Build(place: child, base: frame.name, kind: frame.kind, places: [child], content: content)
        }

        private func rebuild(_ frame: Frame) -> Build {
            var build = Build(kind: frame.kind)
            var above = stack.dropLast()
            var next = frame.place
            build.outside = frame.place == nil ? frame.name : nil
            while let place = next {
                if above.last?.place == place, let content = above.popLast()?.content {
                    build.content = content
                    return build
                }
                build.places.append(place)
                build.outside = outside[place]
                let base = table.bases[place]
                next = base == Git.Pack.Table.unknown ? nil : Int(base)
            }
            return build
        }

        private mutating func finish() {
            guard let done = build, done.places.isEmpty, let content = done.content else { return }
            build = nil
            guard let place = done.place else {
                stack[stack.endIndex - 1].content = content
                held += content.count
                return shrink()
            }
            var hasher = NIST.FIPS.`180`.SHA1.Hasher(kind: done.kind, size: content.count)
            hasher.update(content)
            guard let name = Git.Pack.Name(hasher.finalize()) else { return }
            table.name(place, name)
            found(place, name: name, kind: done.kind, size: content.count, base: done.base)
            push(place, name: name, kind: done.kind, content: content)
        }

        private mutating func ask() {
            let waiting = table.waiting[wait]
            if isWaiting(Int(waiting.place)) { asked = waiting.name }
            wait = table.waiting[wait...].index(partitioning: { $0.name > waiting.name })
        }

        private func check() throws(Git.Pack.Error) {
            var missing: [Git.Pack.Name] = []
            for wait in table.waiting where missing.last != wait.name && isWaiting(Int(wait.place)) {
                missing.append(wait.name)
            }
            guard missing.isEmpty else { throw .missing(missing.map { Git.Object.ID($0) }) }
        }
    }
#endif
