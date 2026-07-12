import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

private let canvasSize = 1024
private let workspace = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
private let conceptsURL = workspace.appendingPathComponent("scratch/icon-concepts", isDirectory: true)
private let appIconSetURL = workspace.appendingPathComponent("ReFocus/Assets.xcassets/AppIcon.appiconset", isDirectory: true)
private let defaultIconURL = appIconSetURL.appendingPathComponent("refocus-app-icon-focus-window.png")
private let darkIconURL = appIconSetURL.appendingPathComponent("refocus-app-icon-focus-window-dark.png")
private let tintedIconURL = appIconSetURL.appendingPathComponent("refocus-app-icon-focus-window-tinted.png")
private let macIconNamePrefix = "refocus-app-icon-mac"

private struct Palette {
    static let inkTop = color("#101013")
    static let inkMid = color("#18181D")
    static let inkBottom = color("#232329")
    static let panel = color("#202026")
    static let panelDeep = color("#0D0D10")
    static let ivory = color("#F2F2F0")
    static let mist = color("#D6CFC2")
    static let proofStone = color("#D8C7A3")
    static let stone = color("#D8C7A3")
    static let graphite = color("#303039")
}

private func color(_ hex: String, alpha: CGFloat = 1) -> CGColor {
    let trimmed = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
    let value = UInt32(trimmed, radix: 16) ?? 0
    let red = CGFloat((value >> 16) & 0xff) / 255
    let green = CGFloat((value >> 8) & 0xff) / 255
    let blue = CGFloat(value & 0xff) / 255
    return CGColor(red: red, green: green, blue: blue, alpha: alpha)
}

private func alpha(_ color: CGColor, _ value: CGFloat) -> CGColor {
    color.copy(alpha: value) ?? color
}

private func makeContext(width: Int = canvasSize, height: Int = canvasSize, opaque: Bool = false) -> CGContext {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bytesPerRow = width * 4
    let alphaInfo = opaque ? CGImageAlphaInfo.noneSkipFirst : CGImageAlphaInfo.premultipliedFirst
    let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | alphaInfo.rawValue

    guard let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: bytesPerRow,
        space: colorSpace,
        bitmapInfo: bitmapInfo
    ) else {
        fatalError("Could not create app icon graphics context")
    }

    context.setShouldAntialias(true)
    context.setAllowsAntialiasing(true)
    return context
}

private func linearGradient(_ context: CGContext, colors: [CGColor], start: CGPoint, end: CGPoint) {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let locations = colors.enumerated().map { CGFloat($0.offset) / CGFloat(max(colors.count - 1, 1)) }
    guard let gradient = CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: locations) else { return }
    context.drawLinearGradient(
        gradient,
        start: start,
        end: end,
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    )
}

private func radialGradient(
    _ context: CGContext,
    colors: [CGColor],
    center: CGPoint,
    startRadius: CGFloat,
    endRadius: CGFloat
) {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let locations = colors.enumerated().map { CGFloat($0.offset) / CGFloat(max(colors.count - 1, 1)) }
    guard let gradient = CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: locations) else { return }
    context.drawRadialGradient(
        gradient,
        startCenter: center,
        startRadius: startRadius,
        endCenter: center,
        endRadius: endRadius,
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    )
}

private func roundedRectPath(_ rect: CGRect, radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

private func drawRotated(_ context: CGContext, around center: CGPoint, by radians: CGFloat, _ draw: () -> Void) {
    context.saveGState()
    context.translateBy(x: center.x, y: center.y)
    context.rotate(by: radians)
    context.translateBy(x: -center.x, y: -center.y)
    draw()
    context.restoreGState()
}

private func drawBaseField(_ context: CGContext, quiet: Bool = false) {
    let bounds = CGRect(x: 0, y: 0, width: canvasSize, height: canvasSize)
    context.addRect(bounds)
    context.clip()
    linearGradient(
        context,
        colors: [
            quiet ? color("#121216") : color("#111115"),
            quiet ? color("#18181D") : color("#1B1B20"),
            quiet ? color("#202026") : color("#27272E")
        ],
        start: CGPoint(x: 70, y: 980),
        end: CGPoint(x: 960, y: 56)
    )
}

private func drawDistractionFragments(_ context: CGContext, opacity: CGFloat = 1) {
    let fragments: [(CGRect, CGFloat, CGColor)] = [
        (CGRect(x: 72, y: 822, width: 254, height: 46), -0.19, alpha(Palette.ivory, 0.15 * opacity)),
        (CGRect(x: 126, y: 718, width: 174, height: 38), 0.24, alpha(Palette.proofStone, 0.08 * opacity)),
        (CGRect(x: 46, y: 534, width: 232, height: 44), -0.33, alpha(Palette.graphite, 0.34 * opacity)),
        (CGRect(x: 106, y: 334, width: 166, height: 42), 0.13, alpha(Palette.ivory, 0.11 * opacity)),
        (CGRect(x: 704, y: 844, width: 216, height: 44), 0.17, alpha(Palette.mist, 0.10 * opacity)),
        (CGRect(x: 776, y: 676, width: 186, height: 40), -0.25, alpha(Palette.ivory, 0.12 * opacity)),
        (CGRect(x: 718, y: 438, width: 250, height: 48), 0.30, alpha(Palette.proofStone, 0.07 * opacity)),
        (CGRect(x: 792, y: 228, width: 160, height: 40), -0.12, alpha(Palette.ivory, 0.10 * opacity)),
        (CGRect(x: 238, y: 104, width: 118, height: 36), -0.26, alpha(Palette.ivory, 0.10 * opacity)),
        (CGRect(x: 586, y: 86, width: 192, height: 38), 0.21, alpha(Palette.graphite, 0.28 * opacity))
    ]

    for (rect, angle, fill) in fragments {
        drawRotated(context, around: CGPoint(x: rect.midX, y: rect.midY), by: angle) {
            context.addPath(roundedRectPath(rect, radius: rect.height / 2))
            context.setFillColor(fill)
            context.fillPath()
        }
    }

    context.saveGState()
    context.setLineCap(.round)
    context.setLineWidth(32)
    for index in 0..<7 {
        let x = CGFloat(20 + index * 154)
        context.setStrokeColor(color("#FFFFFF", alpha: index == 3 ? 0.035 * opacity : 0.020 * opacity))
        context.move(to: CGPoint(x: x, y: -40))
        context.addLine(to: CGPoint(x: x + 196, y: 1070))
        context.strokePath()
    }
    context.restoreGState()
}

private func drawRing(
    _ context: CGContext,
    outer: CGRect,
    inner: CGRect,
    outerRadius: CGFloat,
    innerRadius: CGFloat,
    colors: [CGColor]
) {
    context.saveGState()
    context.addPath(roundedRectPath(outer, radius: outerRadius))
    context.addPath(roundedRectPath(inner, radius: innerRadius))
    context.clip(using: .evenOdd)
    linearGradient(
        context,
        colors: colors,
        start: CGPoint(x: outer.minX - 40, y: outer.maxY + 40),
        end: CGPoint(x: outer.maxX + 70, y: outer.minY - 70)
    )
    context.restoreGState()
}

private func drawColon(_ context: CGContext, center: CGPoint, radius: CGFloat, upper: CGColor, lower: CGColor) {
    context.saveGState()
    context.setShadow(offset: .zero, blur: radius * 0.72, color: alpha(lower, 0.28))
    context.setFillColor(upper)
    context.fillEllipse(in: CGRect(
        x: center.x - radius,
        y: center.y + radius * 0.46,
        width: radius * 2,
        height: radius * 2
    ))
    context.setFillColor(lower)
    context.fillEllipse(in: CGRect(
        x: center.x - radius,
        y: center.y - radius * 2.46,
        width: radius * 2,
        height: radius * 2
    ))
    context.restoreGState()
}

private func drawWebsiteList(
    _ context: CGContext,
    in rect: CGRect,
    accent: CGColor,
    muted: Bool = false
) {
    context.saveGState()
    context.setShadow(
        offset: CGSize(width: 0, height: -12),
        blur: rect.width * 0.07,
        color: color("#000000", alpha: muted ? 0.26 : 0.38)
    )
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.setLineWidth(rect.width * 0.076)
    context.setStrokeColor(alpha(Palette.ivory, muted ? 0.70 : 0.90))
    context.move(to: CGPoint(x: rect.minX + rect.width * 0.18, y: rect.maxY - rect.height * 0.16))
    context.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.18, y: rect.maxY - rect.height * 0.16))
    context.strokePath()

    let rows: [(CGFloat, CGFloat)] = [
        (0.62, 0.52),
        (0.48, 0.44),
        (0.34, 0.58)
    ]

    for (position, widthFactor) in rows {
        let y = rect.minY + rect.height * position
        let bulletRadius = rect.width * 0.044

        context.setFillColor(alpha(Palette.ivory, muted ? 0.74 : 0.94))
        context.fillEllipse(in: CGRect(
            x: rect.minX + rect.width * 0.18 - bulletRadius,
            y: y - bulletRadius,
            width: bulletRadius * 2,
            height: bulletRadius * 2
        ))

        context.setLineWidth(rect.width * 0.060)
        context.setStrokeColor(alpha(Palette.ivory, muted ? 0.42 : 0.60))
        context.move(to: CGPoint(x: rect.minX + rect.width * 0.31, y: y))
        context.addLine(to: CGPoint(x: rect.minX + rect.width * (0.31 + widthFactor), y: y))
        context.strokePath()
    }

    context.setLineWidth(rect.width * 0.118)
    context.setStrokeColor(alpha(accent, muted ? 0.82 : 0.96))
    context.move(to: CGPoint(x: rect.minX + rect.width * 0.20, y: rect.minY + rect.height * 0.22))
    context.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.12, y: rect.minY + rect.height * 0.42))
    context.strokePath()
    context.restoreGState()
}

private func drawFocusDot(
    _ context: CGContext,
    center: CGPoint,
    radius: CGFloat,
    fill: CGColor,
    muted: Bool
) {
    let rect = CGRect(
        x: center.x - radius,
        y: center.y - radius,
        width: radius * 2,
        height: radius * 2
    )

    context.saveGState()
    context.setFillColor(alpha(fill, muted ? 0.82 : 0.96))
    context.fillEllipse(in: rect)
    context.restoreGState()
}

private func drawFocusCutMark(
    _ context: CGContext,
    accent: CGColor,
    muted: Bool = false
) {
    let dotFill = muted ? Palette.mist : Palette.ivory
    let upper = CGPoint(x: 318, y: 628)
    let lower = CGPoint(x: 318, y: 398)

    drawFocusDot(context, center: upper, radius: 70, fill: dotFill, muted: muted)
    drawFocusDot(context, center: lower, radius: 70, fill: dotFill, muted: muted)

    let slashRect = CGRect(x: 388, y: 430, width: 486, height: 150)
    let slashCenter = CGPoint(x: slashRect.midX, y: slashRect.midY)

    drawRotated(context, around: slashCenter, by: 0.53) {
        context.saveGState()
        context.setShadow(
            offset: CGSize(width: 0, height: -10),
            blur: 28,
            color: color("#000000", alpha: muted ? 0.16 : 0.22)
        )
        context.addPath(roundedRectPath(slashRect, radius: slashRect.height / 2))
        context.setFillColor(alpha(accent, muted ? 0.82 : 0.98))
        context.fillPath()
        context.restoreGState()
    }
}

private func drawCenteredWebsiteListIcon(
    _ context: CGContext,
    accent: CGColor,
    muted: Bool = false
) {
    let listRect = CGRect(x: 204, y: 154, width: 616, height: 716)

    context.saveGState()
    context.setShadow(
        offset: CGSize(width: 0, height: -18),
        blur: 58,
        color: color("#000000", alpha: muted ? 0.28 : 0.40)
    )
    drawWebsiteList(context, in: listRect, accent: accent, muted: muted)
    context.restoreGState()
}

private func drawFloatingMacDockIcon(_ context: CGContext) {
    radialGradient(
        context,
        colors: [color("#000000", alpha: 0.26), color("#000000", alpha: 0.0)],
        center: CGPoint(x: 512, y: 492),
        startRadius: 12,
        endRadius: 360
    )

    drawFocusCutMark(context, accent: Palette.proofStone)
}

private func drawFocusWindow(_ context: CGContext) {
    drawBaseField(context)
    drawFocusCutMark(context, accent: Palette.proofStone)
}

private func drawDarkFocusWindow(_ context: CGContext) {
    drawBaseField(context, quiet: true)
    drawFocusCutMark(context, accent: color("#D6CFC2"), muted: true)
}

private func drawTintedFocusWindow(_ context: CGContext) {
    context.setFillColor(color("#111111"))
    context.fill(CGRect(x: 0, y: 0, width: canvasSize, height: canvasSize))

    drawFocusCutMark(context, accent: color("#FFFFFF"), muted: true)
}

private func drawSyncChannel(_ context: CGContext) {
    drawBaseField(context)
    drawDistractionFragments(context, opacity: 0.72)

    context.saveGState()
    context.setLineWidth(42)
    context.setLineCap(.round)
    context.setStrokeColor(alpha(Palette.mist, 0.88))
    context.addArc(center: CGPoint(x: 512, y: 512), radius: 274, startAngle: 0.76, endAngle: 3.04, clockwise: false)
    context.strokePath()
    context.setStrokeColor(alpha(Palette.proofStone, 0.82))
    context.addArc(center: CGPoint(x: 512, y: 512), radius: 274, startAngle: 3.86, endAngle: 6.24, clockwise: false)
    context.strokePath()
    context.restoreGState()

    let left = CGRect(x: 280, y: 322, width: 220, height: 312)
    let right = CGRect(x: 524, y: 322, width: 220, height: 312)
    for rect in [left, right] {
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -14), blur: 42, color: color("#000000", alpha: 0.44))
        context.addPath(roundedRectPath(rect, radius: 52))
        context.setFillColor(Palette.panelDeep)
        context.fillPath()
        context.restoreGState()

        context.addPath(roundedRectPath(rect.insetBy(dx: 26, dy: 30), radius: 34))
        context.setStrokeColor(alpha(Palette.ivory, 0.52))
        context.setLineWidth(16)
        context.strokePath()
    }
    drawColon(context, center: CGPoint(x: 512, y: 520), radius: 36, upper: Palette.ivory, lower: Palette.mist)
}

private func drawQuietSwitch(_ context: CGContext) {
    drawBaseField(context)
    drawDistractionFragments(context, opacity: 0.60)

    let outer = CGRect(x: 330, y: 168, width: 364, height: 688)
    let inner = CGRect(x: 394, y: 232, width: 236, height: 560)

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -22), blur: 70, color: color("#000000", alpha: 0.52))
    context.addPath(roundedRectPath(outer, radius: 182))
    context.setFillColor(Palette.panelDeep)
    context.fillPath()
    context.restoreGState()

    drawRing(
        context,
        outer: outer,
        inner: inner,
        outerRadius: 182,
        innerRadius: 118,
        colors: [Palette.ivory, Palette.mist, Palette.proofStone]
    )
    context.addPath(roundedRectPath(CGRect(x: 414, y: 258, width: 196, height: 196), radius: 98))
    context.setFillColor(Palette.mist)
    context.fillPath()
    drawColon(context, center: CGPoint(x: 512, y: 612), radius: 38, upper: Palette.ivory, lower: alpha(Palette.ivory, 0.86))
}

private func drawSignalCut(_ context: CGContext) {
    drawBaseField(context)

    context.saveGState()
    context.setLineCap(.round)
    for index in 0..<9 {
        context.setLineWidth(index == 4 ? 56 : 38)
        context.setStrokeColor(color("#FFFFFF", alpha: index == 4 ? 0.12 : 0.045))
        let x = CGFloat(-40 + index * 130)
        context.move(to: CGPoint(x: x, y: 40))
        context.addLine(to: CGPoint(x: x + 420, y: 984))
        context.strokePath()
    }
    context.restoreGState()

    drawRotated(context, around: CGPoint(x: 512, y: 512), by: -0.24) {
        context.addPath(roundedRectPath(CGRect(x: 194, y: 430, width: 636, height: 164), radius: 82))
        context.setFillColor(Palette.panelDeep)
        context.fillPath()
        context.addPath(roundedRectPath(CGRect(x: 220, y: 456, width: 584, height: 112), radius: 56))
        context.setStrokeColor(Palette.mist)
        context.setLineWidth(26)
        context.strokePath()
    }
    drawColon(context, center: CGPoint(x: 512, y: 532), radius: 50, upper: Palette.ivory, lower: Palette.mist)
}

private func drawColonVault(_ context: CGContext) {
    drawBaseField(context)
    drawDistractionFragments(context, opacity: 0.48)

    context.saveGState()
    context.addPath(roundedRectPath(CGRect(x: 222, y: 236, width: 580, height: 536), radius: 148))
    context.setFillColor(Palette.panelDeep)
    context.fillPath()
    context.addPath(roundedRectPath(CGRect(x: 250, y: 264, width: 524, height: 480), radius: 126))
    context.setStrokeColor(alpha(Palette.ivory, 0.22))
    context.setLineWidth(22)
    context.strokePath()
    context.restoreGState()

    context.saveGState()
    context.setLineWidth(38)
    context.setLineCap(.round)
    context.setStrokeColor(Palette.mist)
    context.addArc(center: CGPoint(x: 512, y: 512), radius: 238, startAngle: 0.18, endAngle: 2.56, clockwise: false)
    context.strokePath()
    context.setStrokeColor(Palette.proofStone)
    context.addArc(center: CGPoint(x: 512, y: 512), radius: 238, startAngle: 3.34, endAngle: 6.02, clockwise: false)
    context.strokePath()
    context.restoreGState()

    drawColon(context, center: CGPoint(x: 512, y: 536), radius: 72, upper: Palette.ivory, lower: Palette.mist)
}

private func render(_ draw: (CGContext) -> Void) -> CGImage {
    let context = makeContext()
    draw(context)
    guard let translucentImage = context.makeImage() else {
        fatalError("Could not render app icon")
    }

    let flatContext = makeContext(opaque: true)
    flatContext.setFillColor(Palette.inkTop)
    flatContext.fill(CGRect(x: 0, y: 0, width: canvasSize, height: canvasSize))
    flatContext.draw(translucentImage, in: CGRect(x: 0, y: 0, width: canvasSize, height: canvasSize))

    guard let opaqueImage = flatContext.makeImage() else {
        fatalError("Could not flatten app icon")
    }
    return opaqueImage
}

private func renderTransparent(_ draw: (CGContext) -> Void) -> CGImage {
    let context = makeContext(opaque: false)
    context.clear(CGRect(x: 0, y: 0, width: canvasSize, height: canvasSize))
    draw(context)

    guard let image = context.makeImage() else {
        fatalError("Could not render transparent app icon")
    }
    return image
}

private func resize(_ image: CGImage, to size: Int) -> CGImage {
    let context = makeContext(width: size, height: size, opaque: true)
    context.interpolationQuality = .high
    context.setFillColor(Palette.inkTop)
    context.fill(CGRect(x: 0, y: 0, width: size, height: size))
    context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))

    guard let resized = context.makeImage() else {
        fatalError("Could not resize app icon to \(size)")
    }
    return resized
}

private func resizeTransparent(_ image: CGImage, to size: Int) -> CGImage {
    let context = makeContext(width: size, height: size, opaque: false)
    context.interpolationQuality = .high
    context.clear(CGRect(x: 0, y: 0, width: size, height: size))
    context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))

    guard let resized = context.makeImage() else {
        fatalError("Could not resize transparent app icon to \(size)")
    }
    return resized
}

private func writePNG(_ image: CGImage, to url: URL) throws {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "IconFactory", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not create PNG destination"])
    }
    CGImageDestinationAddImage(destination, image, [kCGImagePropertyPNGDictionary: [:]] as CFDictionary)
    if !CGImageDestinationFinalize(destination) {
        throw NSError(domain: "IconFactory", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not write PNG at \(url.path)"])
    }
}

private func writeContactSheet(_ images: [(String, CGImage)], to url: URL) throws {
    let tile = 256
    let gap = 32
    let columns = 3
    let rows = Int(ceil(Double(images.count) / Double(columns)))
    let width = columns * tile + (columns + 1) * gap
    let height = rows * tile + (rows + 1) * gap
    let context = makeContext(width: width, height: height, opaque: true)

    context.setFillColor(Palette.inkTop)
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    for (index, image) in images.enumerated() {
        let column = index % columns
        let row = rows - 1 - index / columns
        let rect = CGRect(
            x: gap + column * (tile + gap),
            y: gap + row * (tile + gap),
            width: tile,
            height: tile
        )
        context.draw(image.1, in: rect)
    }

    guard let sheet = context.makeImage() else {
        fatalError("Could not create icon contact sheet")
    }
    try writePNG(sheet, to: url)
}

try FileManager.default.createDirectory(at: conceptsURL, withIntermediateDirectories: true)

let concepts: [(String, CGImage)] = [
    ("refocus-icon-01-focus-cut.png", render(drawFocusWindow)),
    ("refocus-icon-02-sync-channel.png", render(drawSyncChannel)),
    ("refocus-icon-03-quiet-switch.png", render(drawQuietSwitch)),
    ("refocus-icon-04-signal-cut.png", render(drawSignalCut)),
    ("refocus-icon-05-colon-vault.png", render(drawColonVault))
]

for concept in concepts {
    try writePNG(concept.1, to: conceptsURL.appendingPathComponent(concept.0))
}

let selected = concepts[0].1
let selectedMac = renderTransparent(drawFloatingMacDockIcon)
try writePNG(selected, to: defaultIconURL)
try writePNG(render(drawDarkFocusWindow), to: darkIconURL)
try writePNG(render(drawTintedFocusWindow), to: tintedIconURL)
try writeContactSheet(concepts, to: conceptsURL.appendingPathComponent("refocus-icon-contact-sheet.png"))

for size in [16, 32, 64, 128, 256, 512, 1024] {
    try writePNG(
        resizeTransparent(selectedMac, to: size),
        to: appIconSetURL.appendingPathComponent("\(macIconNamePrefix)-\(size).png")
    )
}

print("Generated icon concepts in \(conceptsURL.path)")
print("Installed selected icon at \(defaultIconURL.path)")
