//
//  Prefs.swift
//  MenuBarFolder
//
//  Per-instance display preferences (sort order + folder grouping). Each
//  pinned folder keeps its OWN settings, keyed by its path, so two menu-bar
//  folders can sort differently.
//

import Foundation

/// How entries inside a folder menu are ordered.
enum SortMode: String, CaseIterable, Codable, Sendable {
    case name          // A → Z
    case dateAdded     // newest added first
    case dateModified  // most recently modified first
    case size          // largest first

    var title: String {
        switch self {
        case .name:         return "Name (A–Z)"
        case .dateAdded:    return "Date added (newest)"
        case .dateModified: return "Date modified (newest)"
        case .size:         return "Size (largest)"
        }
    }
}

/// Menu-bar icon appearance for one pinned folder or group.
///
/// - `letters`: the template folder glyph with the name's 1–2 leading
///   characters, auto-tinted by the menu bar for light/dark.
/// - `appIcon`: the app's own colored square, optionally recolored per pin.
enum PinIconStyle: String, CaseIterable, Codable, Sendable {
    case appIcon
    case letters

    var title: String {
        switch self {
        case .appIcon: return "App Icon"
        case .letters: return "Letters"
        }
    }
}

/// A plain sRGB color stored component-wise, so it round-trips through JSON
/// without depending on AppKit.
struct PinColor: Codable, Equatable, Sendable {
    var r: Double
    var g: Double
    var b: Double
}

/// The preset palette offered under "Icon Color". Blue is the built-in look,
/// so it is stored as "no override" (`nil`) rather than an explicit color.
enum PinIconPreset: String, CaseIterable, Sendable {
    case blue, purple, green, orange, red, graphite

    var title: String {
        switch self {
        case .blue:     return "Blue"
        case .purple:   return "Purple"
        case .green:    return "Green"
        case .orange:   return "Orange"
        case .red:      return "Red"
        case .graphite: return "Graphite"
        }
    }

    var color: PinColor? {
        switch self {
        case .blue:     return nil
        case .purple:   return PinColor(r: 0.49, g: 0.24, b: 1.00)
        case .green:    return PinColor(r: 0.11, g: 0.73, b: 0.33)
        case .orange:   return PinColor(r: 1.00, g: 0.58, b: 0.00)
        case .red:      return PinColor(r: 1.00, g: 0.23, b: 0.19)
        case .graphite: return PinColor(r: 0.36, g: 0.39, b: 0.44)
        }
    }
}

/// Per-pin icon configuration, persisted with the rest of the display options.
/// `nil` at the owner level means "never configured — use the pre-change
/// default", which lets older saves decode unchanged.
struct PinIconConfig: Codable, Equatable, Sendable {
    var style: PinIconStyle
    var color: PinColor?

    init(style: PinIconStyle, color: PinColor? = nil) {
        self.style = style
        self.color = color
    }
}

/// The options handed to the background directory reader.
struct DisplayOptions: Codable, Sendable {
    var sort: SortMode
    var foldersOnTop: Bool
    /// Optional display-only name shown in the menu bar instead of the folder's
    /// real name. `nil` (also: absent in previously saved JSON) means "use the
    /// folder's own display name" — the field is optional so old settings
    /// without it still decode.
    var alias: String?
    /// Menu-bar icon style + color. `nil` (absent in older saves) falls back
    /// to the pre-change look (Letters); keep this Optional so the synthesized
    /// decoder uses `decodeIfPresent` and never fails on old JSON.
    var icon: PinIconConfig? = nil

    /// Default for a folder that has never been configured.
    static let `default` = DisplayOptions(sort: .dateAdded, foldersOnTop: true)
}

/// How bookmark entries are ordered. Unlike folders, the default is the
/// browser's own order, and there is no size option.
enum BookmarkSortMode: String, CaseIterable, Codable, Sendable {
    case browser       // as stored in the browser
    case name          // A → Z
    case dateAdded     // newest added first

    var title: String {
        switch self {
        case .browser:   return "Browser order"
        case .name:      return "Name (A–Z)"
        case .dateAdded: return "Date added (newest)"
        }
    }
}

struct BookmarkDisplayOptions: Codable, Sendable {
    var sort: BookmarkSortMode
    var foldersOnTop: Bool

    /// Default: exactly as the browser shows them.
    static let `default` = BookmarkDisplayOptions(sort: .browser, foldersOnTop: false)
}

/// Per-instance display preferences, persisted as `id -> options`. Folder and
/// bookmark instances use separate keyspaces.
enum InstancePrefs {

    private static let folderKey = "instanceDisplay"
    private static let bookmarkKey = "instanceBookmarkDisplay"

    // Folders
    static func options(for id: String) -> DisplayOptions { load(folderKey)[id] ?? .default }
    static func set(_ options: DisplayOptions, for id: String) { save(options, id, folderKey) }

    /// All folder aliases in one decode (path → alias), so building a menu
    /// with many subfolder rows doesn't re-read UserDefaults once per row.
    /// Empty-string aliases are dropped: they can't come from the UI (the
    /// rename entries turn blank input into nil), so one means hand-tampered
    /// data — treat it as unset and fall back to the folder's real name.
    static func aliasSnapshot() -> [String: String] {
        let all: [String: DisplayOptions] = load(folderKey)
        return all.compactMapValues { $0.alias }.filter { !$0.value.isEmpty }
    }

    // Bookmarks
    static func bookmarkOptions(for id: String) -> BookmarkDisplayOptions { load(bookmarkKey)[id] ?? .default }
    static func setBookmark(_ options: BookmarkDisplayOptions, for id: String) { save(options, id, bookmarkKey) }

    // MARK: storage

    private static func load<T: Codable>(_ key: String) -> [String: T] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([String: T].self, from: data) else { return [:] }
        return decoded
    }

    private static func save<T: Codable>(_ value: T, _ id: String, _ key: String) {
        var all: [String: T] = load(key)
        all[id] = value
        if let data = try? JSONEncoder().encode(all) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
