// Les symboles SF de l'interface redessinée (popover, réglages, menus), en masques PNG :
// les vrais dessins de l'app, pas des imitations. Lancé par render.cjs, sortie hors git.
//
//   swift src/marketing/symbols.swift <dossier> <nom>[@<graisse>]…
//
// symbols.json : largeur et hauteur de chaque symbole pour un corps de 1 point.
import AppKit

let weights: [String: NSFont.Weight] = ["regular": .regular, "medium": .medium, "semibold": .semibold]
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
let body: CGFloat = 100

var sizes: [String: [CGFloat]] = [:]
for argument in CommandLine.arguments.dropFirst(2) {
    let parts = argument.split(separator: "@").map(String.init)
    let configuration = NSImage.SymbolConfiguration(pointSize: body, weight: weights[parts.count > 1 ? parts[1] : "regular"]!)
    guard let image = NSImage(systemSymbolName: parts[0], accessibilityDescription: nil)?.withSymbolConfiguration(configuration),
          let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(image.size.width.rounded(.up)),
                                        pixelsHigh: Int(image.size.height.rounded(.up)), bitsPerSample: 8, samplesPerPixel: 4,
                                        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
    else { fatalError("Symbole introuvable : \(argument)") }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    image.draw(in: NSRect(x: 0, y: 0, width: bitmap.pixelsWide, height: bitmap.pixelsHigh))
    NSGraphicsContext.current = nil
    try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("\(argument).png"))
    sizes[argument] = [image.size.width / body, image.size.height / body]
}
let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
try encoder.encode(sizes).write(to: folder.appendingPathComponent("symbols.json"))
