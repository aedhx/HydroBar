#!/usr/bin/env swift
// Génère les icônes d'app alternatives du pack Soutien à partir de l'icône principale.
// Usage : swift make-alt-icons.swift <input.png> <outdir>
// Sortie : AppIcon-{Night,Lagoon,Amber,Coral}.png, 1024x1024 sRGB sans alpha.

import CoreImage
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

guard CommandLine.arguments.count == 3 else {
    FileHandle.standardError.write(Data("usage: make-alt-icons.swift <input.png> <outdir>\n".utf8))
    exit(1)
}
let input = URL(fileURLWithPath: CommandLine.arguments[1])
let outDir = URL(fileURLWithPath: CommandLine.arguments[2])
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

guard let source = CIImage(contentsOf: input) else { fatalError("cannot read \(input.path)") }
let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!
let ciContext = CIContext(options: [.workingColorSpace: sRGB, .outputColorSpace: sRGB])

func filtered(_ name: String, _ params: [String: Any]) -> CIImage {
    guard let filter = CIFilter(name: name) else { fatalError("no filter \(name)") }
    filter.setValue(source, forKey: kCIInputImageKey)
    for (key, value) in params { filter.setValue(value, forKey: key) }
    return filter.outputImage!
}

let variants: [(String, CIImage)] = [
    ("AppIcon-Night", filtered("CIColorControls", [kCIInputBrightnessKey: -0.25, kCIInputSaturationKey: 0.6])),
    ("AppIcon-Lagoon", filtered("CIHueAdjust", [kCIInputAngleKey: -0.5])),
    ("AppIcon-Amber", filtered("CIHueAdjust", [kCIInputAngleKey: 3.1])),
    ("AppIcon-Coral", filtered("CIHueAdjust", [kCIInputAngleKey: 2.65]))
]

let side = 1024
for (name, image) in variants {
    guard let cg = ciContext.createCGImage(image, from: CGRect(x: 0, y: 0, width: side, height: side)) else {
        fatalError("render failed for \(name)")
    }
    // Contexte opaque : pas de canal alpha dans le PNG (exigé pour les icônes d'app).
    guard let bitmap = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                                 space: sRGB, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
        fatalError("context failed")
    }
    bitmap.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
    bitmap.fill(CGRect(x: 0, y: 0, width: side, height: side))
    bitmap.draw(cg, in: CGRect(x: 0, y: 0, width: side, height: side))
    guard let flat = bitmap.makeImage() else { fatalError("flatten failed") }
    let url = outDir.appendingPathComponent("\(name).png")
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fatalError("destination failed")
    }
    CGImageDestinationAddImage(dest, flat, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("write failed") }
    print("wrote \(url.path)")
}
