import Foundation
import AppKit

// --- Configuration ---
let appIconPath = "/Users/asherjames/.gemini/antigravity/brain/3728f3bd-b9f7-449e-84a4-2e4b739df861/app_icon_final_1771480471030.png"
let statusBarIconPath = "/Users/asherjames/.gemini/antigravity/brain/3728f3bd-b9f7-449e-84a4-2e4b739df861/app_icon_final_1771480471030.png"
let outputDir = "/Users/asherjames/Projects/scripts/dockQuit/DockQuit/Sources/DockQuit/Resources"

// --- Helper Functions ---

func resizeImage(image: NSImage, to size: NSSize) -> NSImage? {
    let newImage = NSImage(size: size)
    newImage.lockFocus()
    image.draw(in: NSRect(origin: .zero, size: size),
               from: NSRect(origin: .zero, size: image.size),
               operation: .copy,
               fraction: 1.0)
    newImage.unlockFocus()
    return newImage
}

func saveImage(image: NSImage, to path: String) {
    guard let tiffData = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiffData),
          let pngData = bitmap.representation(using: .png, properties: [:]) else {
        print("Failed to convert image to PNG: \(path)")
        return
    }
    try? pngData.write(to: URL(fileURLWithPath: path))
}

/// Extracts the white broom from the Option C icon for use as a menu bar template image.
/// White/near-white pixels → black & opaque (the broom shape).
/// All other (background) pixels → transparent.
func extractBroomAsTemplate(image: NSImage) -> NSImage? {
    guard let tiffData = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiffData),
          let cgImage = bitmap.cgImage else { return nil }

    let width = bitmap.pixelsWide
    let height = bitmap.pixelsHigh
    let bytesPerPixel = 4
    let bytesPerRow = bytesPerPixel * width

    var data = [UInt8](repeating: 0, count: height * bytesPerRow)
    let context = CGContext(data: &data,
                            width: width,
                            height: height,
                            bitsPerComponent: 8,
                            bytesPerRow: bytesPerRow,
                            space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

    for y in 0..<height {
        for x in 0..<width {
            let offset = (y * bytesPerRow) + (x * bytesPerPixel)
            let r = Int(data[offset])
            let g = Int(data[offset + 1])
            let b = Int(data[offset + 2])

            // White/near-white = broom → make it solid black
            if r > 180 && g > 180 && b > 180 {
                data[offset]     = 0   // R
                data[offset + 1] = 0   // G
                data[offset + 2] = 0   // B
                data[offset + 3] = 255 // Opaque
            } else {
                // Background → transparent
                data[offset + 3] = 0
            }
        }
    }

    if let newCGImage = context.makeImage() {
        return NSImage(cgImage: newCGImage, size: image.size)
    }
    return nil
}

// --- Main ---

// Create output dir if needed
try? FileManager.default.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

// 1. Process App Icon -> .iconset -> .icns
if let originalAppIcon = NSImage(contentsOfFile: appIconPath) {
    let iconsetPath = outputDir + "/AppIcon.iconset"
    try? FileManager.default.createDirectory(atPath: iconsetPath, withIntermediateDirectories: true)
    
    let sizes = [16, 32, 64, 128, 256, 512, 1024]
    for size in sizes {
        // 1x
        if let resized = resizeImage(image: originalAppIcon, to: NSSize(width: size, height: size)) {
            saveImage(image: resized, to: "\(iconsetPath)/icon_\(size)x\(size).png")
        }
        
        // 2x (for 512 and below, since 1024 is max)
        if size <= 512 {
            if let resized2x = resizeImage(image: originalAppIcon, to: NSSize(width: size*2, height: size*2)) {
                saveImage(image: resized2x, to: "\(iconsetPath)/icon_\(size)x\(size)@2x.png")
            }
        }
    }
    
    // Convert to .icns using iconutil
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
    process.arguments = ["-c", "icns", iconsetPath, "-o", "\(outputDir)/AppIcon.icns"]
    try? process.run()
    process.waitUntilExit()
    
    // Cleanup iconset folder
    try? FileManager.default.removeItem(atPath: iconsetPath)
    
    print("AppIcon.icns generated at \(outputDir)/AppIcon.icns")
} else {
    print("Failed to load app icon from \(appIconPath)")
}

// 2. Process Status Bar Icon -> MenuBarIcon.png
if let originalStatusIcon = NSImage(contentsOfFile: statusBarIconPath) {
    // Resize to 18x18 (1x) and 36x36 (2x)
    // Make transparent first
    if let templateIcon = extractBroomAsTemplate(image: originalStatusIcon) {
        if let icon1x = resizeImage(image: templateIcon, to: NSSize(width: 18, height: 18)) {
            saveImage(image: icon1x, to: "\(outputDir)/MenuBarIcon.png")
        }
        if let icon2x = resizeImage(image: templateIcon, to: NSSize(width: 36, height: 36)) {
            saveImage(image: icon2x, to: "\(outputDir)/MenuBarIcon@2x.png")
        }
        print("MenuBarIcon generated at \(outputDir)")
    } else {
        print("Failed to extract broom from status icon")
    }
} else {
    print("Failed to load status bar icon from \(statusBarIconPath)")
}
