#!/usr/bin/swift

import AppKit
import CoreImage
import Foundation

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let source = root.appendingPathComponent("lib/resources/images_png/logo_png.png")
let destination = root.appendingPathComponent("lib/resources/images_png/logo_png_dev.png")
let context = CIContext(options: [.useSoftwareRenderer: true])
let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

guard let image = CIImage(contentsOf: source) else {
  fatalError("Cannot read source icon at \(source.path)")
}
let filter = CIFilter(name: "CIColorControls")!
filter.setValue(image, forKey: kCIInputImageKey)
filter.setValue(0.0, forKey: kCIInputSaturationKey)
guard let grayscale = filter.outputImage else {
  fatalError("Cannot convert source icon to grayscale")
}
try FileManager.default.createDirectory(
  at: destination.deletingLastPathComponent(),
  withIntermediateDirectories: true
)
try context.writePNGRepresentation(
  of: grayscale,
  to: destination,
  format: .RGBA8,
  colorSpace: sRGB,
  options: [:]
)
