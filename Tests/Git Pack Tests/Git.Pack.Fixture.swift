#if Pack
    import Binary
    import Byte
    import CRC
    import Git
    import Git_Pack
    import IETF_RFC_1950
    import NIST_FIPS_180

    extension Git.Pack {
        enum Fixture {}
    }

    extension Git.Pack.Fixture {
        static let offsets = bytes(
            """
                5041434b000000020000000aad01789c333430303331514863080c386f2177fde4e59b9f1fd4aed870478f67dbc26400a39d0d409a0b78\
                9c8d8a4b0a42310c00f73d45f682b44dd30f88e851fa4950b0f6512a7a7c153c80b398c5306b320392161bad2532e2504c9062a38f41d0\
                04efac78cca56145b5e5c9f705acb9199f758a3e14ae811352d19c221ae228150b896f8e547eaccb987086433ef12bf7edc6fb3afa114c\
                d03f60f7b5fad47e5d8bff9ad57a0ef506311533f2b70e789c0d8f0701c0300cc3a80842ed7cfec436023ac20449d10ccba187848c0225\
                2ad468d0a2c30f0b1b074e5cb8f1e0c5473c42c48f0c2289229a186289231f29d2e46f4cb2c826875cf2a847893215d41f545453432d75\
                f4a3459b0e3ae9bfb7e9a1973ee63162cc04934c31ffce30cb1cfbf8004b7928d9667a789c7bce789271c249000a85030c66800a789c7b\
                ceb89a71c26a0009ef02d0ad01789c333430303331514863089bdf6e9d6eb72e3c69d32127572e5b4bf9addb6300827f09db9c0b789c8d\
                8e410a02310c45f73d45f78234696d1a10d1a3a469ca088e330c153cbe237800ffe22d1e6ff1c766e62d602386ac6c5db15602aa4c9801\
                b880253c5595565274ab6cf61c3e452cd15a6ab9438bac100221c72a1a51b4e71e1b201772f21ad3b2f99b3fcbd5de32af0f3bea325f3c\
                50f8cd1fbe74bb9def63d85fb11bd37edb7d00cb0c34ccc107789c2d8a410a84300c00ef7d45eec2d2586b2c88b84fa94914c5a24811f7\
                f7abe01c662eb30d8b7286a0e26b1989d00562676da8841d360d96b692403278615f47937fbb026f29cdd9e438c1894f263de00b6decf5\
                8a695ff5731f1d20d917281e1b73df7f78f7200b9a08789c2b294a4d553033334a32354e4c4db64832304c4d35374f32b3b4b43433354c\
                334f3633b24c4b4b36373634374ae64a2c2dc9c82f527054b0497448ad48cc2dc849d54bcecfb5533034378002056d10c90514cdcd2c29\
                49254a31577e5e2a1700d54f2696ad01789c33343030333151486398b276bbce93b5b31b175e0d3062dcefb742e8a28f2f009e3b0bb187\
                c0ee506fc8349655f7b3acc03df7e043d058f0
            """
        )

        static let names = bytes(
            """
                5041434b000000020000000aad01789c333430303331514863080c386f2177fde4e59b9f1fd4aed870478f67dbc26400a39d0d409a0b78\
                9c8d8a4b0a42310c00f73d45f682b44dd30f88e851fa4950b0f6512a7a7c153c80b398c5306b320392161bad2532e2504c9062a38f41d0\
                04efac78cca56145b5e5c9f705acb9199f758a3e14ae811352d19c221ae228150b896f8e547eaccb987086433ef12bf7edc6fb3afa114c\
                d03f60f7b5fad47e5d8bff9ad57a0ef506311533f2b70e789c0d8f0701c0300cc3a80842ed7cfec436023ac20449d10ccba187848c0225\
                2ad468d0a2c30f0b1b074e5cb8f1e0c5473c42c48f0c2289229a186289231f29d2e46f4cb2c826875cf2a847893215d41f545453432d75\
                f4a3459b0e3ae9bfb7e9a1973ee63162cc04934c31ffce30cb1cfbf8004b7928d97694adb72ce4ad9b81a1d5503201bf4ea812d14c4d78\
                9c7bce789271c249000a85030c7694adb72ce4ad9b81a1d5503201bf4ea812d14c4d789c7bceb89a71c26a0009ef02d0ad01789c333430\
                303331514863089bdf6e9d6eb72e3c69d32127572e5b4bf9addb6300827f09db9c0b789c8d8e410a02310c45f73d45f78234696d1a10d1\
                a3a469ca088e330c153cbe237800ffe22d1e6ff1c766e62d602386ac6c5db15602aa4c9801b880253c5595565274ab6cf61c3e452cd15a\
                6ab9438bac100221c72a1a51b4e71e1b201772f21ad3b2f99b3fcbd5de32af0f3bea325f3c50f8cd1fbe74bb9def63d85fb11bd37edb7d\
                00cb0c34ccc107789c2d8a410a84300c00ef7d45eec2d2586b2c88b84fa94914c5a24811f7f7abe01c662eb30d8b7286a0e26b1989d005\
                62676da8841d360d96b692403278615f47937fbb026f29cdd9e438c1894f263de00b6decf58a695ff5731f1d20d917281e1b73df7f78f7\
                200b9a08789c2b294a4d553033334a32354e4c4db64832304c4d35374f32b3b4b43433354c334f3633b24c4b4b36373634374ae64a2c2d\
                c9c82f527054b0497448ad48cc2dc849d54bcecfb5533034378002056d10c90514cdcd2c2949254a31577e5e2a1700d54f2696ad01789c\
                33343030333151486398b276bbce93b5b31b175e0d3062dcefb742e8a28f2f009e3b0bb168520c354eabfa5807b3febc322ec496dbb7a0\
                a2
            """
        )

        static func bytes(_ hex: String) -> [Byte] {
            let digits = Array(hex.utf8)
            return stride(from: 0, to: digits.count, by: 2).compactMap { place in
                UInt8(String(decoding: digits[place..<(place + 2)], as: UTF8.self), radix: 16).map(Byte.init(bitPattern:))
            }
        }

        static func sealed(_ bytes: [Byte]) -> [Byte] {
            bytes + NIST.FIPS.`180`.SHA1.digest(bytes).bytes
        }

        static func pack(_ parts: [[Byte]], version: UInt32 = 2, count: Int? = nil) -> [Byte] {
            let number = UInt32(count ?? parts.count)
            return sealed([Byte](utf8: "PACK") + version.bytes(endianness: .big) + number.bytes(endianness: .big) + parts.joined())
        }

        static func part(_ kind: UInt8, _ content: [Byte], base: [Byte] = [], size: Int? = nil) -> [Byte] {
            header(kind, size: size ?? content.count) + base + IETF.RFC.`1950`.compress(content)
        }

        static func header(_ kind: UInt8, size: Int) -> [Byte] {
            let rest = size >> 4
            let first = Byte(bitPattern: kind << 4 | UInt8(size & 15) | (rest > 0 ? 0x80 : 0))
            return rest > 0 ? [first] + length(rest) : [first]
        }

        static func length(_ value: Int) -> [Byte] {
            var rest = value
            var bytes: [Byte] = []
            repeat {
                let part = UInt8(rest & 0x7f)
                rest >>= 7
                bytes.append(Byte(bitPattern: part | (rest > 0 ? 0x80 : 0)))
            } while rest > 0
            return bytes
        }

        static func name(_ object: Git.Object.ID) -> [Byte] { bytes(object.description) }

        static func delta(base: Int, size: Int, _ instructions: [UInt8]) -> [Byte] {
            length(base) + length(size) + [Byte](bitPatterns: instructions)
        }

        static func index(_ entries: [Entry], pack: [Byte], larges: [UInt64] = [], count: UInt32? = nil) -> [Byte] {
            var bytes = bytes("ff744f6300000002")
            for first in 0..<256 {
                let number = entries.count { $0.id.prefix(1).allSatisfy { Int($0.bitPattern) <= first } }
                bytes += (count ?? UInt32(number)).bytes(endianness: .big)
            }
            bytes += entries.flatMap(\.id)
            bytes += entries.flatMap { $0.checksum.bytes(endianness: .big) as [Byte] }
            bytes += entries.flatMap { $0.position.bytes(endianness: .big) as [Byte] }
            bytes += larges.flatMap { $0.bytes(endianness: .big) as [Byte] }
            return sealed(bytes + pack.suffix(20))
        }
    }
#endif
