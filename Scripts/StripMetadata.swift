import Foundation

// This pass operates on container metadata only. It never decodes or recompresses
// pixels or movie samples. Refuse unfamiliar containers rather than guessing.
enum MediaError: Error {
    case malformed, unsupported, embeddedMetadata
}

typealias Bytes = [UInt8]

func number(_ bytes: Bytes, at offset: Int, count: Int = 4) throws -> Int {
    guard offset >= 0, bytes.count - offset >= count else { throw MediaError.malformed }
    let value = bytes[offset..<(offset + count)].reduce(UInt64(0)) { ($0 << 8) | UInt64($1) }
    guard let n = Int(exactly: value) else { throw MediaError.malformed }
    return n
}

func sizeField(_ value: Int) throws -> Bytes {
    guard var length = UInt32(exactly: value)?.bigEndian else { throw MediaError.malformed }
    return withUnsafeBytes(of: &length) { Array($0) }
}

let pngMagic: Bytes = [137, 80, 78, 71, 13, 10, 26, 10]

func png(_ input: Bytes) throws -> Bytes {
    guard input.starts(with: pngMagic) else { throw MediaError.malformed }
    var output = pngMagic
    var start = pngMagic.count
    while start < input.count {
        let length = try number(input, at: start)
        guard length + 12 <= input.count - start else { throw MediaError.malformed }
        let name = String(decoding: input[(start + 4)..<(start + 8)], as: UTF8.self)
        let end = start + length + 12
        // Omit EXIF, monitor profiles, dimensions in physical units, timestamps
        // and free-form text. Tag the exported RGB samples with standard sRGB.
        switch name {
        case "IHDR":
            output.append(contentsOf: input[start..<end])
            output += [0, 0, 0, 1, 115, 82, 71, 66, 0, 174, 206, 28, 233]
        case "PLTE", "tRNS", "IDAT", "IEND": output.append(contentsOf: input[start..<end])
        case "acTL", "fcTL", "fdAT": throw MediaError.unsupported
        default:
            if input[start + 4] & 32 == 0 { throw MediaError.unsupported }
        }
        start = end
        if name == "IEND" { return output }
    }
    throw MediaError.malformed
}

func icon(_ input: Bytes) throws -> Bytes {
    guard input.starts(with: "icns".utf8), try number(input, at: 4) == input.count else { throw MediaError.malformed }
    var output = Bytes(input.prefix(8))
    var start = 8
    while start < input.count {
        let size = try number(input, at: start + 4)
        guard size >= 8, size <= input.count - start else { throw MediaError.malformed }
        let name = String(decoding: input[start..<(start + 4)], as: UTF8.self)
        let data = Bytes(input[(start + 8)..<(start + size)])
        if name != "info" && name != "TOC " {
            let payload = data.starts(with: pngMagic) ? try png(data) : data
            output.append(contentsOf: input[start..<(start + 4)])
            output += try sizeField(payload.count + 8)
            output += payload
        }
        start += size
    }
    output.replaceSubrange(4..<8, with: try sizeField(output.count))
    return output
}

func movie(_ data: inout Bytes, range: Range<Int>, depth: Int = 0) throws {
    guard depth < 8 else { throw MediaError.malformed }
    var start = range.lowerBound
    while start < range.upperBound {
        guard range.upperBound - start >= 8 else { throw MediaError.malformed }
        let size = try number(data, at: start)
        let name = String(decoding: data[(start + 4)..<(start + 8)], as: UTF8.self)
        let length = size == 0 ? range.upperBound - start : (size == 1 ? try number(data, at: start + 8, count: 8) : size)
        let header = size == 1 ? 16 : 8
        guard length >= header, length <= range.upperBound - start else { throw MediaError.malformed }
        let first = start + header, end = start + length
        switch name {
        case "moov", "trak", "mdia": try movie(&data, range: first..<end, depth: depth + 1)
        case "mvhd", "tkhd", "mdhd":
            guard first < end, data[first] <= 1 else { throw MediaError.unsupported }
            let bytes = data[first] == 0 ? 8 : 16
            guard first + 4 + bytes <= end else { throw MediaError.malformed }
            for position in (first + 4)..<(first + 4 + bytes) { data[position] = 0 }
        case "meta", "udta", "uuid": throw MediaError.embeddedMetadata
        default: break
        }
        start = end
    }
}

for path in CommandLine.arguments.dropFirst() {
    let url = URL(fileURLWithPath: path)
    let original = try Data(contentsOf: url)
    var bytes = Bytes(original)
    switch url.pathExtension.lowercased() {
    case "png": bytes = try png(bytes)
    case "icns": bytes = try icon(bytes)
    case "mp4": try movie(&bytes, range: bytes.indices)
    default: throw MediaError.unsupported
    }
    let cleaned = Data(bytes)
    if cleaned != original { try cleaned.write(to: url, options: .atomic) }
    print(url.lastPathComponent, original.count, "->", cleaned.count)
}
