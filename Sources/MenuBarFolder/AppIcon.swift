//
//  AppIcon.swift
//  MenuBarFolder
//
//  The application icon, drawn programmatically: a squircle with a white
//  folder and a colored label on its front face. Used in the About tab, the
//  top "PinFold" menu item, the default group, and any pin switched to the
//  "App Icon" style (optionally recolored — see StatusIcon.appIconImage).
//  (The per-folder menu-bar icons are a separate, monochrome template — see
//  StatusIcon.)
//

import AppKit

extension PinColor {
    /// sRGB representation for drawing.
    var nsColor: NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: 1) }
}

enum AppIcon {

    /// Draw the app icon at `s` points. `tint` recolors the squircle and its
    /// label; `nil` draws the built-in PinFold blue, byte-identical to the
    /// look before tinting existed.
    static func make(size s: CGFloat, tint: PinColor? = nil) -> NSImage {
        let image = NSImage(size: NSSize(width: s, height: s))
        image.lockFocus()
        defer { image.unlockFocus() }
        guard let ctx = NSGraphicsContext.current?.cgContext else { return image }

        // Gradient stops, label color and shadow all follow the tint. The
        // built-in blue keeps its exact original values.
        let gradient: [CGColor]
        let labelColor: NSColor
        let shadowColor: NSColor
        if let tint {
            let base = clamped(tint.nsColor)
            let light = base.blended(withFraction: 0.28, of: .white) ?? base
            let dark  = base.blended(withFraction: 0.18, of: .black) ?? base
            gradient = [light.cgColor, dark.cgColor]
            // The label sits on the white folder face, so it must be darker
            // than the hue itself to stay legible for light tints.
            labelColor = dark.blended(withFraction: 0.15, of: .black) ?? dark
            shadowColor = dark.withAlphaComponent(0.35)
        } else {
            gradient = [
                NSColor(srgbRed: 0.40, green: 0.74, blue: 1.00, alpha: 1).cgColor,
                NSColor(srgbRed: 0.04, green: 0.40, blue: 0.93, alpha: 1).cgColor,
            ]
            labelColor = NSColor(srgbRed: 0.06, green: 0.42, blue: 0.92, alpha: 1)
            shadowColor = NSColor(srgbRed: 0, green: 0.12, blue: 0.4, alpha: 0.35)
        }

        // Background squircle with a vertical gradient + soft top sheen.
        let rect = CGRect(x: 0, y: 0, width: s, height: s).insetBy(dx: s * 0.055, dy: s * 0.055)
        let radius = rect.width * 0.2237
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        ctx.saveGState()
        path.addClip()
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: gradient as CFArray, locations: [0, 1]) {
            ctx.drawLinearGradient(grad, start: CGPoint(x: rect.midX, y: rect.maxY),
                                   end: CGPoint(x: rect.midX, y: rect.minY), options: [])
        }
        let sheen = NSBezierPath(ovalIn: CGRect(x: rect.minX - rect.width * 0.1, y: rect.midY,
                                                width: rect.width * 1.2, height: rect.height * 0.8))
        NSColor(white: 1, alpha: 0.10).setFill()
        sheen.fill()
        ctx.restoreGState()

        // White folder with a soft drop shadow.
        let folderConfig = NSImage.SymbolConfiguration(pointSize: s * 0.46, weight: .medium)
            .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))
        guard let folder = NSImage(systemSymbolName: "folder.fill", accessibilityDescription: nil)?
            .withSymbolConfiguration(folderConfig) else { return image }

        let fw = folder.size.width, fh = folder.size.height
        let fr = CGRect(x: (s - fw) / 2, y: (s - fh) / 2 + s * 0.03, width: fw, height: fh)
        NSGraphicsContext.current?.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = shadowColor
        shadow.shadowBlurRadius = s * 0.03
        shadow.shadowOffset = NSSize(width: 0, height: -s * 0.015)
        shadow.set()
        folder.draw(in: fr)
        NSGraphicsContext.current?.restoreGraphicsState()

        // "MB" on the folder's front face.
        let baseFont = NSFont.systemFont(ofSize: s * 0.205, weight: .heavy)
        let font = NSFont(descriptor: baseFont.fontDescriptor.withDesign(.rounded) ?? baseFont.fontDescriptor,
                          size: s * 0.205) ?? baseFont
        let para = NSMutableParagraphStyle(); para.alignment = .center
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: labelColor,
            .paragraphStyle: para,
            .kern: s * 0.004,
        ]
        let str = NSAttributedString(string: "MB", attributes: attrs)
        let ts = str.size()
        str.draw(at: CGPoint(x: (s - ts.width) / 2, y: fr.minY + fr.height * 0.085))

        return image
    }

    /// Keep a tint readable against BOTH light and dark menu bars: clamp HSB
    /// brightness while preserving hue and saturation. Near-white and
    /// near-black inputs get pulled into [0.25, 0.88].
    private static func clamped(_ color: NSColor) -> NSColor {
        guard let rgb = color.usingColorSpace(.sRGB) else { return color }
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        rgb.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        let v = min(max(b, 0.25), 0.88)
        guard abs(v - b) > 0.001 else { return rgb }
        return NSColor(hue: h, saturation: s, brightness: v, alpha: a)
            .usingColorSpace(.sRGB) ?? rgb
    }
}
