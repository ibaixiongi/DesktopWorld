import Foundation

/// Fast-forward an entire day of simulation without starting the desktop UI.
/// Rebuild with the core sources so the check also works on older SwiftPM layouts.
@main
struct DayCheck {
    static func main() throws {
        let t = Town(seed: 12928)
        let base = Date(timeIntervalSince1970: 1_800_000_000)
        let actions: [EventKind] = [.copy, .trash, .launch, .download]
        var levels = Set<District>()
        var weather = Set<Weather>()
        var poses = Set<Pose>()
        var jobs = 0
        var naps = 0
        var peakSaveSize = 0
        let watch = Date()
        for minute in 0..<(8 * 60) {
            t.setCalendar(base.addingTimeInterval(60 * Double(minute)))
            var c = MachineConditions()
            c.supply = minute % 60 < 15 ? .charging : .battery
            c.battery = 22 + minute % 70
            c.online = minute % 17 != 0
            c.pressure = minute % 23 == 0 ? .warning : .normal
            c.playing = (minute % 40) >= 30
            t.setConditions(c)
            t.setSystem(busy: (minute % 7) == 5, idle: false)
            t.weatherChoice = [Weather.clear, .snow, .storm, .rain, .automatic][(minute / 24) % 5]
            for key in 0..<3 {
                if minute % 11 == 0 && key == 0 {
                    t.visit(minute % 12, action: .coffee)
                    t.sendHome(minute % 12)
                }
                let task = actions[(3 * minute + key) % 4]
                t.emit(WorldEvent(task, from: .system))
                jobs += 1
                t.advance(20)
                levels.insert(t.district)
                weather.insert(t.weather)
                poses.formUnion(t.residents.map(\.pose))
                precondition(t.pendingCount <= 12 && t.journal.count <= 60)
                for r in t.residents {
                    precondition(r.history.notes.count <= 8 && (0...1).contains(r.energy) && (0...1).contains(r.happiness))
                    precondition((0..<Map.width).contains(r.cityPoint.x) && (0..<Map.height).contains(r.cityPoint.y))
                }
            }
            if (minute + 1) % 60 == 0 {
                let before = t.activeSeconds
                t.setSystem(busy: false, idle: true)
                t.advance(60)
                naps += 1
                precondition(before == t.activeSeconds)
                let date = base.addingTimeInterval(t.elapsed)
                let data = try JSONEncoder().encode(t.archive(now: date))
                peakSaveSize = max(peakSaveSize, data.count)
                let reopened = Town()
                reopened.restore(try JSONDecoder().decode(CityArchive.self, from: data), now: date)
                precondition(t.activeSeconds == reopened.activeSeconds)
                precondition(t.residents.map(\.history) == reopened.residents.map(\.history))
                print(
                    "hour", (minute + 1) / 60, "level", t.district.rawValue, "completed",
                    t.residents.reduce(0) { $0 + $1.completed }, "pending", t.pendingCount, "save", data.count)
            }
        }
        t.advance(120)
        let completed = t.residents.reduce(0) { $0 + $1.completed }
        print(
            "simulated", t.elapsed, "active", t.activeSeconds, "idle breaks", naps, "all stages", levels.count, "weather",
            weather.count, "poses", poses.count, "dispatched", jobs, "completed", completed, "save bytes max", peakSaveSize,
            "wall", Date().timeIntervalSince(watch))
        let passes =
            t.jobs == 0 && t.pendingCount == 0 && abs(t.activeSeconds - 28800) < 0.001 && levels.count == 6
            && t.district == .airship && completed == jobs
        print(passes ? "PASS" : "FAIL")
        if !passes { exit(1) }

    }
}
