// Disegna l'icona dell'app partendo da public/favicon.svg.
//   swift mac/icon.swift <favicon.svg> <out.png> <lato>
import AppKit
let a = CommandLine.arguments
let size = CGFloat(Double(a[3])!)
let svg = NSImage(contentsOf: URL(fileURLWithPath: a[1]))!
let img = NSImage(size: NSSize(width: size, height: size))
img.lockFocus()
let bg = NSBezierPath(roundedRect: NSRect(x: size*0.06, y: size*0.06, width: size*0.88, height: size*0.88), xRadius: size*0.2, yRadius: size*0.2)
NSColor(red: 0.90, green: 0.93, blue: 0.98, alpha: 1).setFill(); bg.fill()
svg.draw(in: NSRect(x: size*0.16, y: size*0.16, width: size*0.68, height: size*0.68))
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
