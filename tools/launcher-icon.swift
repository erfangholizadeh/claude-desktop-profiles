// launcher-icon: draw the user's own Claude icon with a colored letter badge
// and set it as the custom Finder icon of one launcher app.
//
//   launcher-icon <base.png> <letter> <RRGGBB> <launcher.app> [<out.png>]
//
// The base image comes from the user's local /Applications/Claude.app at
// install time; no Claude artwork ships with this repository.
// A custom Finder icon is used (not an .icns inside the bundle) because recent
// macOS versions draw bundle .icns-only icons inside a gray frame.

import AppKit

let args = CommandLine.arguments
guard args.count >= 5,
      let base = NSImage(contentsOfFile: args[1]),
      let hex = UInt32(args[3], radix: 16) else {
    FileHandle.standardError.write("usage: launcher-icon <base.png> <letter> <RRGGBB> <launcher.app> [<out.png>]\n".data(using: .utf8)!)
    exit(2)
}
let letter = args[2]
let app = args[4]
let color = NSColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255,
                    green: CGFloat((hex >> 8) & 0xff) / 255,
                    blue: CGFloat(hex & 0xff) / 255, alpha: 1)

let size: CGFloat = 1024
guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { exit(1) }
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGraphicsContext.current?.imageInterpolation = .high

base.draw(in: NSRect(x: 0, y: 0, width: size, height: size))

// Badge in the bottom-right corner (AppKit's origin is bottom-left).
let cx: CGFloat = 770, cy: CGFloat = 254, r: CGFloat = 200, ring: CGFloat = 22

NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.30)
shadow.shadowBlurRadius = 24
shadow.shadowOffset = NSSize(width: 0, height: -8)
shadow.set()
NSColor.white.setFill()
NSBezierPath(ovalIn: NSRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)).fill()
NSGraphicsContext.restoreGraphicsState()

color.setFill()
let inner = r - ring
NSBezierPath(ovalIn: NSRect(x: cx - inner, y: cy - inner, width: 2 * inner, height: 2 * inner)).fill()

let font = NSFont.systemFont(ofSize: 250, weight: .bold)
let text = NSAttributedString(string: letter, attributes: [.font: font, .foregroundColor: NSColor.white])
// Center the capital letter: the baseline sits at origin.y - descender.
let baseline = cy - font.capHeight / 2
text.draw(at: NSPoint(x: cx - text.size().width / 2, y: baseline + font.descender))

NSGraphicsContext.restoreGraphicsState()

if args.count >= 6, let png = rep.representation(using: .png, properties: [:]) {
    try? png.write(to: URL(fileURLWithPath: args[5]))
}

let icon = NSImage(size: NSSize(width: size, height: size))
icon.addRepresentation(rep)
if !NSWorkspace.shared.setIcon(icon, forFile: app, options: []) {
    FileHandle.standardError.write("could not set icon on \(app)\n".data(using: .utf8)!)
    exit(1)
}
