import Foundation

/// Deterministic single-threaded model shared by SpriteKit, the offline renderer
/// and the test suite. Only the app delegate knows the real wall clock.
public final class Town {
    public let residents: [Resident] = Profile.all.map(Resident.init)
    public private(set) var elapsed = 0.0
    public private(set) var hour = 11.0
    public private(set) var congestion = 0.0
    public private(set) var systemBusy = false
    public private(set) var systemIdle = false
    public private(set) var studioBadge: AppBadge = .music
    public private(set) var studioName = "音乐"
    public private(set) var studioOrigin = Origin.town
    public private(set) var journal: [JournalEntry] = []
    public private(set) var totals = [EventKind: Int]()
    public private(set) var demo = false
    public private(set) var demoBegan = 0.0
    public var demoTime: Double { (elapsed - demoBegan).truncatingRemainder(dividingBy: Self.tourDuration) }
    public static let tourDuration = 54.0
    public var sky: SkyChoice = .automatic
    public var localHour = 11.0
    public var weatherChoice = Weather.automatic
    public var seasonChoice = Season.automatic
    private var lastWeather: Weather?
    var calendarSeason = Season.spring
    var quarterHour = 0
    public internal(set) var dayIndex = 1
    public internal(set) var activeSeconds: Double = 0
    var nextUnlock = District.turbine.seconds
    public internal(set) var previewDistrict: District?
    var previewEnds = 0.0
    public internal(set) var grandOpening = -20.0
    public internal(set) var conditions = MachineConditions()
    public internal(set) var activeSignals = Set<CitySignal>()
    var manualSignals = Set<CitySignal>()
    var signalsUntil = [CitySignal: Double]()
    public var isResting: Bool { (systemIdle && !demo) || elapsed < restUntil }
    public var crowded: Bool { (systemBusy && !demo) || elapsed < jamUntil }
    public var pendingCount: Int { pending.count }
    public var jobs: Int { residents.filter { $0.job != nil }.count }
    public var building: Resident? { residents.first(where: { $0.job == .launch && $0.pose == .hammer }) }
    public var storeys: Int { building.map { min(7, Int($0.poseTime / 0.83)) } ?? 7 }
    public var deliveryTime: Double? { deliveryStart.map { elapsed - $0 } }
    private(set) var deliveryStart: Double?
    private(set) var mileage = 27.0
    var seed: Seed
    private var serial = 0
    private var pending = [WorldEvent]()
    private var jamUntil = 0.0
    private var restUntil = 0.0
    var nextSocial = 6.0
    private var tourCursor = 0
    private var nextTour = 0.0
    private var tourOnce = false
    private var nextJobCheck = 0.0
    var social = [Social]()
    private var requestedBuilding: WorldEvent?
    private var tourIndex = 0
    private static let tour: [(Double, EventKind)] = [
        (0, .copy), (2.1, .download), (5.8, .trash), (9.3, .launch), (15.1, .cpu),
        (18.8, .copy), (22.0, .download), (27.3, .launch), (33.8, .idle),
    ]
    struct Social {
        let a: Int, b: Int
        let romance: Bool
        var talking = false
    }

    public init(seed: UInt64 = 2408) {
        self.seed = Seed(seed)
        for r in residents {
            switch r.id {
            case 0: r.plan([Step(.wave, 4, left: false, bubble: .note)])
            case 1: r.plan([Step(.stand, 6, left: true), .go(.crossing)])
            case 2: r.plan([Step(.watch, 7, left: false)])
            case 3: r.plan([Step(.pack, 4.5, left: false)])
            case 6: r.plan([Step(.nap, 13, bubble: .zzz)])
            case 7: r.fish(for: 7.5)
            case 10: r.plan([Step(.sip, 8, left: true)])
            case 11: r.plan([Step(.read, 5)])
            default: break
            }
            r.destination = r.profile.start
        }
        introduce(4, 5, romance: true)
        introduce(8, 9, romance: false)
        progressSocial()
        record("总机已开机，十二位居民到齐了。", origin: .town)
    }

    public func setDemo(_ enabled: Bool, once: Bool = false) {
        // Selecting "demo" during the introduction keeps the current scene and
        // makes it loop. Only the initial tour switches back automatically.
        tourOnce = enabled && once
        guard demo != enabled else { return }
        demo = enabled
        previewDistrict = nil
        signalsUntil.removeAll()
        manualSignals.removeAll()
        activeSignals.removeAll()
        pending.removeAll { $0.origin == .demo || $0.origin == .system }
        if enabled {
            demoBegan = elapsed
            tourCursor = 0
            nextTour = elapsed
            runDemo()
        } else {
            jamUntil = elapsed
            restUntil = elapsed
            record("城市开始跟随这台 Mac 的节奏。", origin: .town)
        }
        updateTime()
        syncSignals(silent: true)
    }
    public func setSystem(busy: Bool, idle: Bool) {
        let wasBusy = systemBusy, wasIdle = systemIdle
        systemBusy = busy
        systemIdle = idle
        guard !demo else { return }
        if busy && !wasBusy { log(WorldEvent(.cpu, from: .system)) }
        if idle && !wasIdle {
            log(WorldEvent(.idle, from: .system))
            sendOnBreak()
        }
    }
    public func emit(_ event: WorldEvent) {
        if demo && event.origin == .system { return }
        switch event.kind {
        case .cpu:
            jamUntil = max(jamUntil, elapsed + (event.origin == .demo ? 12 : 15))
            log(event)
        case .idle:
            jamUntil = elapsed
            restUntil = elapsed + 21
            sendOnBreak()
            log(event)
        default:
            if let i = pending.firstIndex(where: { $0.kind == event.kind && $0.origin == event.origin }) {
                if event.kind == .launch {
                    pending[i] = event
                } else {
                    pending[i].count = min(999, pending[i].count + event.count)
                }
            } else {
                if pending.count >= 12 { pending.removeFirst() }
                if event.origin == .manual { pending.insert(event, at: 0) } else { pending.append(event) }
            }
            dispatch()
        }
    }

    /// Cap individual integration steps. Rendering controls the amount of
    /// catch-up after a sleep. Tests can advance long spans without losing work.
    public func advance(_ delta: Double) {
        guard delta >= 0 && delta.isFinite else { return }
        updateTime()
        var rest = delta
        while rest > 0.0000001 {
            let dt = min(1.0 / 15, rest)
            rest -= dt
            elapsed += dt
            advanceProgress(dt)
            if previewDistrict != nil && elapsed >= previewEnds { previewDistrict = nil }
            if demo {
                if tourOnce && elapsed - demoBegan >= Self.tourDuration - 0.000001 {
                    setDemo(false)
                } else {
                    runDemo()
                    updateTime()
                }
            }
            congestion = min(1, max(0, congestion + dt * (crowded ? 0.62 : -0.35)))
            mileage += dt * (29 - 28 * congestion)
            if let start = deliveryStart, elapsed - start >= 11 { deliveryStart = nil }
            for r in residents {
                let oldPose = r.pose
                r.advance(dt, congestion: congestion, hour: hour)
                if oldPose != r.pose {
                    if r.indoors {
                        r.history.remember(.returned, day: dayIndex)
                        record(r.profile.name + "回到" + r.home.name + "，亮起了窗灯。", origin: .town, resident: r.id)
                    } else if r.pose == .dance && activeSignals.contains(.music) {
                        r.history.remember(.concert, day: dayIndex)
                    }
                }
                if r.pose == .snowman && r.poseTime >= 4.3 && r.poseTime - dt < 4.3 {
                    r.history.remember(.snowman, day: dayIndex)
                }
                if r.pose == .reel && oldPose != .reel {
                    r.happiness = min(1, r.happiness + 0.12)
                    let find: Keepsake
                    switch r.prize {
                    case .fish: find = .fish
                    case .mouse: find = .mouse
                    case .boot: find = .boot
                    case .disk: find = .disk
                    }
                    r.history.remember(find, day: dayIndex)
                    record(r.profile.name + "钓起了" + r.prize.rawValue + "！", origin: .town, resident: r.id)
                }
                if r.pose == .reel && r.finished && r.available { r.catches += 1 }
                if r.job == .launch && r.pose == .hammer, let event = requestedBuilding {
                    studioBadge = event.badge ?? .star
                    studioName = event.appName ?? studioBadge.sample
                    studioOrigin = event.origin
                    requestedBuilding = nil
                }
                if r.finished, let job = r.job { complete(job, by: r) }
            }
            progressSocial()
            if elapsed >= nextJobCheck {
                if lastWeather != weather {
                    lastWeather = weather
                    noticeWeather()
                }
                if demo || !signalsUntil.isEmpty {
                    syncSignals()
                    signalsUntil = signalsUntil.filter { $0.value > elapsed }
                }
                if !pending.isEmpty { dispatch() }
                nextJobCheck = elapsed + 0.25
            }
            if elapsed > nextSocial { trySocial() }
            for r in residents where r.finished && r.available { planLife(r) }
        }
    }

    private func updateTime() {
        hour = sky.hour ?? (demo ? (demoTime / Self.tourDuration * 24 + 9).truncatingRemainder(dividingBy: 24) : localHour)
    }
    private func runDemo() {
        guard elapsed >= nextTour else { return }
        let kind = Self.tour[tourCursor].1
        emit(WorldEvent(kind, from: .demo))
        let t = Self.tour[tourCursor].0
        tourCursor = (tourCursor + 1) % Self.tour.count
        let delay = Self.tour[tourCursor].0 - t + (tourCursor == 0 ? Self.tourDuration : 0)
        nextTour += delay
    }
    func record(_ text: String, origin: Origin, event: EventKind? = nil, resident: Int? = nil) {
        serial += 1
        journal.insert(
            JournalEntry(id: serial, time: elapsed, message: text, event: event, origin: origin, residentID: resident), at: 0)
        if journal.count > 60 { journal.removeLast(journal.count - 60) }
    }
    private func log(_ event: WorldEvent, worker: Resident? = nil) {
        record(event.headline, origin: event.origin, event: event.kind, resident: worker?.id)
        totals[event.kind, default: 0] += event.count
    }
    private func dispatch() {
        var waiting: [WorldEvent] = []
        for event in pending {
            let busy = residents.contains { $0.job == event.kind }
            if busy || (event.kind == .download && truck != nil) {
                waiting.append(event)
                continue
            }
            let start: Stop
            let specialist: Int
            switch event.kind {
            case .copy:
                start = .printer
                specialist = 0
            case .trash:
                start = .sorting
                specialist = 1
            case .launch:
                start = .studio
                specialist = 2
            case .download:
                start = .depot
                specialist = 3
            default: continue
            }
            func cost(_ r: Resident) -> Double {
                var result = r.position.distance(to: start.point)
                if r.id == specialist { result -= 70 }
                if r.pose == .nap || r.pose == .fish || r.pose == .reel { result += 100 }
                return result + (1 - r.energy) * 25
            }
            let staff = residents.filter(\.available)
            guard let worker = staff.min(by: { cost($0) < cost($1) }) else {
                waiting.append(event)
                continue
            }
            startWork(worker, on: event)
        }
        pending = waiting
    }

    private func startWork(_ r: Resident, on event: WorldEvent) {
        var ticket = event
        var itinerary: [Step] = []
        let done = Step(.cheer, 1.1, bubble: .check, thought: "交差！去喝一杯？")
        switch event.kind {
        case .copy:
            itinerary = [
                .go(.printer, .run, "复印社又有单了！"),
                Step(.pack, 0.85, left: true, bubble: .exclamation, thought: "封箱，再贴一张易碎标签。"),
                .go(.plazaW, .carry, "注意轻放，里面装着一个灵感。"),
                .go(.plazaN, .carry, "这个纸箱居然有点烫手。"),
                .go(.terminal, .carry, "总机就在前面啦。"),
                Step(.pack, 0.72, left: false, thought: "原件和副本，一份都不少。"), done,
            ]
        case .trash:
            itinerary = [
                .go(.sorting, .run, "谁预约了上门回收？"),
                Step(.collect, 1.15, left: false, bubble: .cloud, thought: "分类好啦。"),
                .go(.plazaE, .haul, "让一让，满载的回收车！"),
                .go(.studio, .haul, "借道工地，绕开咖啡店。"),
                .go(.factory, .haul, "这车垃圾有点重。"),
                Step(.collect, 0.9, left: false, thought: "来，送进回收口。"), done,
            ]
        case .download:
            deliveryStart = elapsed
            itinerary = [
                .go(.depot, .run, "货车快到了。"), Step(.wave, 4.7, left: false, thought: "往这边，再靠左一点。"),
                Step(.pack, 1.7, left: false, bubble: .exclamation), Step(.cheer, 1.15, left: false, bubble: .check),
            ]
        case .launch:
            if ticket.badge == nil {
                let options: [AppBadge] = [.compass, .code, .note, .chat, .music, .camera, .pencil, .mail, .terminal]
                ticket.badge = options[tourIndex % options.count]
                tourIndex += 1
            }
            if ticket.appName == nil { ticket.appName = ticket.badge?.sample }
            requestedBuilding = ticket
            itinerary = [
                .go(.studio, .run, "收到新的图纸。"),
                Step(.hammer, 6.45, left: false, bubble: .wrench, thought: "正在搭建「\(ticket.appName ?? "新应用")」。"), done,
            ]
        default: return
        }
        r.plan(itinerary, job: event.kind)
        log(ticket, worker: r)
    }
    private func complete(_ job: EventKind, by r: Resident) {
        r.completed += 1
        r.history.remember(.work, day: dayIndex)
        r.job = nil
        r.happiness = min(1, r.happiness + 0.055)
        let detail: String
        switch job {
        case .copy: detail = "把副本送到了总机。"
        case .trash: detail = "把废料推进了回收厂。"
        case .download: detail = "核对完最后一箱货。"
        case .launch: detail = "挂上了「\(studioName)」的招牌。"
        default: return
        }
        record(r.profile.name + detail, origin: .town, event: job, resident: r.id)
    }
}
