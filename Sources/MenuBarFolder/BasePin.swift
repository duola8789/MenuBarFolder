//
//  BasePin.swift
//  MenuBarFolder
//
//  Shared base for a single menu-bar icon. Concrete pins (a folder, a browser
//  bookmark source) own their content; the base owns the status item and the
//  common top "PinFold" submenu (program controls + add/close commands).
//

import AppKit

@MainActor
class BasePin: NSObject {

    let statusItem: NSStatusItem
    weak var app: AppDelegate?

    /// The shared color panel currently driving this pin's tint, if any.
    private var colorPanel: NSColorPanel?

    /// Which pin last targeted the shared panel. NSColorPanel has no readable
    /// target, so this marks ownership (like a weak ref) for safe detaching.
    private static weak var colorPanelOwner: BasePin?

    init(app: AppDelegate) {
        self.app = app
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
    }

    /// Remove this icon from the menu bar.
    func teardown() {
        detachColorPanel()
        NSStatusBar.system.removeStatusItem(statusItem)
    }

    /// Drop any cached content so the next open re-reads. Overridden as needed.
    func clearCache() {}

    /// Per-instance "Display" items (sort / grouping) inserted as a section in
    /// the MenuBarFolder submenu. Empty by default; overridden by pins.
    func displaySectionItems() -> [NSMenuItem] { [] }

    // MARK: icon style / color (shared by folder + group pins)

    /// The pin's current icon config; `nil` means "never configured".
    func iconConfig() -> PinIconConfig? { nil }

    /// Persist a new icon config into the pin's own store.
    func setIconConfig(_ config: PinIconConfig) {}

    /// Re-draw the status button after an icon change.
    func refreshIconChrome() {}

    /// Effective style, applying the "never configured" fallback. Folder pins
    /// inherit Letters; the group pin overrides this so the default group
    /// still falls back to App Icon.
    func effectiveIconStyle() -> PinIconStyle { iconConfig()?.style ?? .letters }

    /// "Icon Style ▸" submenu: App Icon vs Letters, radio-checked.
    func makeIconStyleMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Icon Style", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        let current = effectiveIconStyle()
        for style in PinIconStyle.allCases {
            let mi = NSMenuItem(title: style.title,
                                action: #selector(setIconStyle(_:)), keyEquivalent: "")
            mi.target = self
            mi.representedObject = style.rawValue
            mi.state = (style == current) ? .on : .off
            sub.addItem(mi)
        }
        item.submenu = sub
        return item
    }

    /// "Icon Color ▸" submenu: six presets + Custom…. Disabled (whole parent)
    /// while the style is Letters, since the template icon is auto-tinted.
    func makeIconColorMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Icon Color", action: nil, keyEquivalent: "")
        let usable = effectiveIconStyle() == .appIcon
        item.isEnabled = usable
        let sub = NSMenu()
        sub.autoenablesItems = false   // our own enablement, not AppKit's
        let current = iconConfig()?.color
        for preset in PinIconPreset.allCases {
            let mi = NSMenuItem(title: preset.title,
                                action: #selector(setIconColor(_:)), keyEquivalent: "")
            mi.target = self
            mi.representedObject = preset.rawValue
            mi.state = (current == preset.color) ? .on : .off
            mi.image = Self.swatch(for: preset.color)
            mi.isEnabled = usable
            sub.addItem(mi)
        }
        sub.addItem(.separator())
        let custom = NSMenuItem(title: "Custom…",
                                action: #selector(customIconColor), keyEquivalent: "")
        custom.target = self
        custom.isEnabled = usable
        sub.addItem(custom)
        item.submenu = sub
        return item
    }

    @objc private func setIconStyle(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let style = PinIconStyle(rawValue: raw) else { return }
        var config = iconConfig() ?? PinIconConfig(style: style)
        config.style = style
        setIconConfig(config)
        refreshIconChrome()
    }

    @objc private func setIconColor(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let preset = PinIconPreset(rawValue: raw) else { return }
        applyIconColor(preset.color)
    }

    private func applyIconColor(_ color: PinColor?) {
        var config = iconConfig() ?? PinIconConfig(style: effectiveIconStyle())
        config.color = color
        setIconConfig(config)
        refreshIconChrome()
    }

    /// Open the system color picker, targeting this pin. The panel is a
    /// process-wide singleton, so resetting target/action here keeps picks
    /// from leaking to whichever pin used it last.
    @objc private func customIconColor() {
        let panel = NSColorPanel.shared
        colorPanel = panel
        Self.colorPanelOwner = self
        panel.showsAlpha = false
        panel.setTarget(self)
        panel.setAction(#selector(iconColorPanelChanged(_:)))
        panel.color = (iconConfig()?.color ?? Self.defaultBlue).nsColor
        panel.orderFront(nil)
    }

    @objc private func iconColorPanelChanged(_ sender: NSColorPanel) {
        guard let rgb = sender.color.usingColorSpace(.sRGB) else { return }
        applyIconColor(PinColor(r: Double(rgb.redComponent),
                                g: Double(rgb.greenComponent),
                                b: Double(rgb.blueComponent)))
    }

    /// Stop receiving picks if this pin is closed while its panel is open.
    private func detachColorPanel() {
        if let panel = colorPanel, Self.colorPanelOwner === self {
            panel.setTarget(nil)
            panel.setAction(nil)
            Self.colorPanelOwner = nil
        }
        colorPanel = nil
    }

    /// A small rounded swatch for the color submenu.
    private static func swatch(for color: PinColor?) -> NSImage {
        let c = (color ?? defaultBlue).nsColor
        let image = NSImage(size: NSSize(width: 12, height: 12))
        image.lockFocus()
        c.setFill()
        NSBezierPath(roundedRect: NSRect(x: 1, y: 1, width: 10, height: 10),
                     xRadius: 3, yRadius: 3).fill()
        image.unlockFocus()
        image.isTemplate = false
        return image
    }

    private static let defaultBlue = PinColor(r: 0.04, g: 0.40, b: 0.93)

    /// Wording of the item that closes THIS menu-bar instance (a folder or a
    /// bookmarks source). "Menu instance" is the umbrella term for either —
    /// and makes clear nothing on disk (the folder, the browser's bookmarks)
    /// is touched.
    var closeTitle: String { "Close This Menu Instance" }

    /// The top "PinFold ▸" item: program controls and add/close commands.
    /// Lives at the top of every pin's menu so it never requires scrolling.
    func makeAppMenuItem() -> NSMenuItem {
        let appItem = NSMenuItem(title: "PinFold", action: nil, keyEquivalent: "")
        appItem.image = AppIcon.make(size: 36)
        appItem.image?.size = NSSize(width: 18, height: 18)

        let menu = NSMenu()

        let settings = NSMenuItem(title: "Settings…",
                                  action: #selector(AppDelegate.openSettings), keyEquivalent: ",")
        settings.target = app
        menu.addItem(settings)

        // Per-instance display options live here as a section, so they don't add
        // a separate item to the main dropdown (which is mostly content).
        let display = displaySectionItems()
        if !display.isEmpty {
            menu.addItem(.separator())
            for item in display { menu.addItem(item) }
        }

        menu.addItem(.separator())

        let addFolder = NSMenuItem(title: "Open Another Folder…",
                                   action: #selector(openAnotherFolder), keyEquivalent: "n")
        addFolder.target = self
        menu.addItem(addFolder)

        let addGroup = NSMenuItem(title: "New Folder Group…",
                                  action: #selector(newFolderGroup), keyEquivalent: "")
        addGroup.target = self
        menu.addItem(addGroup)

        let addBookmarks = NSMenuItem(title: "Open Browser Bookmarks…",
                                      action: #selector(addBookmarks), keyEquivalent: "")
        addBookmarks.target = self
        menu.addItem(addBookmarks)

        let close = NSMenuItem(title: closeTitle, action: #selector(closeThis), keyEquivalent: "w")
        close.target = self
        menu.addItem(close)

        menu.addItem(.separator())

        menu.addItem(NSMenuItem(title: "Quit PinFold",
                                action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        appItem.submenu = menu
        return appItem
    }

    // MARK: shared actions

    @objc func openAnotherFolder() { app?.addFolderViaPicker() }
    @objc func addBookmarks() { app?.addBookmarksViaChooser() }
    @objc func newFolderGroup() { app?.createNewGroup() }
    @objc func closeThis() { app?.closePin(self) }
}
