#if Pack
    import Binary
    import Byte

    extension Swift.Array where Element == Byte {
        func number<Number: FixedWidthInteger>(at position: Int) -> Number? {
            let end = position + MemoryLayout<Number>.size
            guard position >= 0, end <= count else { return nil }
            return Number(bytes: self[position..<end], endianness: .big)
        }
    }
#endif
