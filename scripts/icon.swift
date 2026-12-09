import AppKit
let size = 1024
let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
    NSColor(srgbRed: 0.02, green: 0.38, blue: 0.21, alpha: 1).setFill()
    rect.fill()
    for side in [0,1] {
        let p = NSBezierPath()
        let x: CGFloat = side == 0 ? 500 : 524
        let outer: CGFloat = side == 0 ? 202 : 822
        p.move(to: NSPoint(x: x, y: 310))
        p.curve(to: NSPoint(x: outer, y: 350), controlPoint1: NSPoint(x: x, y: 365), controlPoint2: NSPoint(x: outer, y: 410))
        p.line(to: NSPoint(x: outer, y: 730))
        p.curve(to: NSPoint(x: x, y: 675), controlPoint1: NSPoint(x: outer, y: 770), controlPoint2: NSPoint(x: x, y: 745))
        p.close()
        (side == 0 ? NSColor.white : NSColor(srgbRed: 0.82, green: 0.12, blue: 0.18, alpha: 1)).setFill()
        p.fill()
    }
    return true
}
let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
