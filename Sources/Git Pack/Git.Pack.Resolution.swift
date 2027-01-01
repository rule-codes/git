#if Pack
    import Byte
    import Cardinal
    import Git

    extension Git.Pack {
        struct Resolution {
            let bytes: [Byte]
            let records: [Record]
            let limit: Int
            var bases: [Int?]
            var found: [Entry?]
            var followers: [Int: [Int]] = [:]
            var waiting: [Git.Object.ID: [Int]] = [:]
            var places: [Git.Object.ID: Int] = [:]

            init(bytes: [Byte], records: [Record], limit: Int) {
                self.bytes = bytes
                self.records = records
                self.limit = limit
                bases = Array(repeating: nil, count: records.count)
                found = Array(repeating: nil, count: records.count)
            }
        }
    }

    extension Git.Pack.Resolution {
        var entries: [Git.Pack.Entry] { found.compactMap(\.self) }

        mutating func run(index: Git.Pack.Index?) throws(Git.Pack.Error) {
            for place in records.indices {
                switch records[place].form {
                case .whole: break
                case .offset(let base): followers[base, default: []].append(place)
                case .name(let base): waiting[base, default: []].append(place)
                }
            }
            for place in records.indices {
                guard case .whole(let kind) = records[place].form else { continue }
                try resolve(from: place, kind: kind)
            }
            guard !waiting.isEmpty else { return }
            let known = Set((index?.entries ?? []).map(\.id))
            let bases = waiting.keys.sorted { $0.description < $1.description }
            let missing = bases.filter { !known.contains($0) }
            throw missing.isEmpty ? .circular(bases) : .missing(missing)
        }

        private mutating func resolve(from root: Int, kind: Git.Object.Kind) throws(Git.Pack.Error) {
            let content = try records[root].content(in: bytes)
            var stack = [Frame(place: root, content: content, pending: enter(root, content, kind: kind, base: nil))]
            while var frame = stack.popLast() {
                guard let place = frame.pending.popLast() else { continue }
                let content = try records[place].content(in: bytes, over: frame.content, limit: limit)
                let pending = enter(place, content, kind: kind, base: frame.place)
                if !frame.pending.isEmpty { stack.append(frame) }
                if !pending.isEmpty { stack.append(Frame(place: place, content: content, pending: pending)) }
            }
        }

        private mutating func enter(_ place: Int, _ content: [Byte], kind: Git.Object.Kind, base: Int?) -> [Int] {
            let id = Git.Object.ID(of: content, kind: kind)
            bases[place] = base
            found[place] = Git.Pack.Entry(
                id: id,
                kind: kind,
                position: records[place].position,
                size: Cardinal(UInt(bitPattern: content.count)),
                base: base.flatMap { found[$0]?.id }
            )
            if places[id] == nil { places[id] = place }
            return (followers.removeValue(forKey: place) ?? []) + (waiting.removeValue(forKey: id) ?? [])
        }
    }
#endif
