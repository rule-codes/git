#if Pack
    public import Byte
    public import Cardinal
    public import Git
    public import Ordinal

    extension Git.Pack {
        public struct Rebuild {
            private let limit: Int
            private var position: Ordinal
            private var end: Int
            private var held: [Byte] = []
            private var form: Form?
            private var inflation: Inflation?
            private var content: [Byte] = []
            private var deltas: [Delta] = []
            private var asked: [Git.Object.ID] = []
            private var step: Step

            public init(at position: Ordinal, limit: Cardinal = 1_073_741_824) {
                self.position = position
                end = Int(bitPattern: position)
                self.limit = Int(clamping: limit)
                step = .read(position)
            }
        }
    }

    extension Git.Pack.Rebuild {
        public func next() -> Step { step }

        public mutating func give(_ bytes: [Byte]) throws(Git.Pack.Error) { try give(bytes[...]) }

        public mutating func give(at position: Ordinal) {
            guard case .base = step else { return }
            start(at: position)
        }

        mutating func give(_ bytes: ArraySlice<Byte>) throws(Git.Pack.Error) {
            guard case .read = step else { return }
            guard !bytes.isEmpty else { throw .truncated(position) }
            end += bytes.count
            step = .read(Ordinal(UInt(bitPattern: end)))
            if inflation != nil { return try inflate(bytes) }
            held += bytes
            guard let header = try Git.Pack.Header(held, at: position) else { return }
            guard Int(clamping: header.size) <= limit else { throw .limit(position) }
            form = header.form
            inflation = Git.Pack.Inflation(size: Int(clamping: header.size), at: position)
            try inflate(held[Int(clamping: header.length)...])
        }

        private mutating func start(at position: Ordinal) {
            self.position = position
            end = Int(bitPattern: position)
            held = []
            form = nil
            inflation = nil
            content = []
            step = .read(position)
        }

        private mutating func inflate(_ bytes: ArraySlice<Byte>) throws(Git.Pack.Error) {
            guard var current = inflation else { return }
            inflation = nil
            var rest = bytes
            while !current.isFinished {
                guard !rest.isEmpty || !current.isWaiting else {
                    inflation = current
                    return
                }
                rest = rest[try current.update(rest, into: &content)...]
            }
            try follow()
        }

        private mutating func follow() throws(Git.Pack.Error) {
            switch form {
            case .whole(let kind):
                while let delta = deltas.popLast() {
                    content = try Git.Pack.Delta.content(
                        of: delta.instructions,
                        over: content,
                        limit: limit,
                        at: delta.position
                    )
                }
                step = .object(content, kind)
                content = []

            case .offset(let base):
                deltas.append(Delta(position: position, instructions: content))
                start(at: base)

            case .name(let base):
                guard !asked.contains(base) else { throw .circular([base]) }
                asked.append(base)
                deltas.append(Delta(position: position, instructions: content))
                step = .base(base)

            case nil: return
            }
        }
    }
#endif
