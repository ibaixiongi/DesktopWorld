import Foundation
import MacSignals
import WorldCore

enum DeskMode: String, Codable, CaseIterable {
    case expanded = "自由", left = "左下角", right = "右下角"
    var corner: Bool { self != .expanded }
}
struct Preferences: Codable {
    var size = IslandSize.normal
    var location = IslandLocation.middle
    var screen = ""
    var positionX = 0.5
    var positionY = 0.4
    var clickThrough = true
    var pinned = true
    var eco = false
    var sky = SkyChoice.automatic
    var shortcut = Shortcut.controlOptionW
    var finder = true
    var folders: [WatchedFolder] = []
    var demo = false
    var hasSeenTour = false

    // Optional storage lets version 1 preferences decode without resetting the
    // user's hotkey, watched folders or an intentionally positioned island.
    private var desk: DeskMode? = .right
    private var hover: Bool?
    private var player: Bool?
    private var climate: Weather?
    private var months: Season?
    var mode: DeskMode {
        get { desk ?? (location == .middle && size == .normal ? .right : .expanded) }
        set { desk = newValue }
    }
    var toolbar: Bool {
        get { hover ?? true }
        set { hover = newValue }
    }
    var music: Bool {
        get { player ?? true }
        set { player = newValue }
    }
    var weather: Weather {
        get { climate ?? .automatic }
        set { climate = newValue }
    }
    var season: Season {
        get { months ?? .automatic }
        set { months = newValue }
    }

    private static let key = "city.preferences.v1"
    static func restore() -> Preferences {
        guard let data = UserDefaults.standard.data(forKey: key),
            let stored = try? JSONDecoder().decode(Preferences.self, from: data)
        else { return Preferences() }
        return stored
    }
    func save() {
        if let data = try? JSONEncoder().encode(self) { UserDefaults.standard.set(data, forKey: Self.key) }
    }
}
extension IslandLocation: Codable {}
extension IslandSize: Codable {}
extension Shortcut: Codable {}
