// swift scripts/sheet.swift [part of a name]
// Joins the pictures in shots/, four to a sheet with their names, so that many screens can be looked at in one go.
import AppKit

let part = CommandLine.arguments.dropFirst().first ?? ""
let folder = "shots", out = "shots/sheets"
let names = try! FileManager.default.contentsOfDirectory(atPath: folder).filter { $0.hasSuffix(".png") && (part.isEmpty || $0.contains(part)) }.sorted()
guard !names.isEmpty else { print("No pictures in shots/ with that name."); exit(1) }
try? FileManager.default.removeItem(atPath: out)
try! FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)

let width: CGFloat = 460, gap: CGFloat = 16, line: CGFloat = 30
for start in stride(from: 0, to: names.count, by: 4) {
    let some = names[start..<min(start + 4, names.count)].compactMap { n in NSImage(contentsOfFile: "\(folder)/\(n)").map { (n, $0) } }
    let height = some.map { width * $0.1.size.height / $0.1.size.width }.max()! + line
    let size = CGSize(width: (width + gap) * CGFloat(some.count) + gap, height: height + gap)
    let c = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
    NSColor.gray.setFill(); CGRect(origin: .zero, size: size).fill()
    for (i, (name, image)) in some.enumerated() {
        let x = gap + CGFloat(i) * (width + gap), h = width * image.size.height / image.size.width
        image.draw(in: CGRect(x: x, y: size.height - line - h, width: width, height: h))
        (name as NSString).draw(at: CGPoint(x: x, y: size.height - line + 6), withAttributes: [.font: NSFont.systemFont(ofSize: 15), .foregroundColor: NSColor.white])
    }
    let file = "\(out)/\(String(format: "%02d", start / 4 + 1)).png"
    try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: file))
    print(file, some.map(\.0).joined(separator: "  "))
}
