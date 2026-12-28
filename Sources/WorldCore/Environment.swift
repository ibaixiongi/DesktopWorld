import Foundation

public enum Weather: String, CaseIterable, Codable, Sendable {
    case automatic = "自动", clear = "晴", rain = "雨", storm = "雷雨", snow = "雪"
    public var wet: Bool { self == .rain || self == .storm }
    public var symbol: String {
        switch self {
        case .automatic: return "sparkles"
        case .clear: return "sun.max.fill"
        case .rain: return "cloud.rain.fill"
        case .storm: return "cloud.bolt.rain.fill"
        case .snow: return "snowflake"
        }
    }
}

public enum Season: String, CaseIterable, Codable, Sendable {
    case automatic = "自动", spring = "春", summer = "夏", autumn = "秋", winter = "冬"
    public static func forMonth(_ month: Int) -> Season {
        switch month {
        case 3...5: return .spring
        case 6...8: return .summer
        case 9...11: return .autumn
        default: return .winter
        }
    }
    /// Local miniature climate. No location lookup or network forecast.
    public func weather(day: Int, quarter: Int) -> Weather {
        let value = (day * 11 + quarter * 7 + quarter / 6) % 20
        switch self {
        case .summer: return value == 4 || value == 13 ? .storm : (value < 4 ? .rain : .clear)
        case .winter: return value < 7 ? .snow : (value == 10 ? .rain : .clear)
        case .autumn: return value < 5 ? .rain : .clear
        default: return value < 6 ? .rain : (value == 13 ? .storm : .clear)
        }
    }
}

public enum CitySignal: Int, CaseIterable, Sendable, Identifiable {
    case charging, offline, memory, music
    public var id: Int { rawValue }
    public var title: String { ["充电", "断网", "内存紧张", "播放音乐"][rawValue] }
    public var symbol: String { ["bolt.fill", "wifi.slash", "memorychip", "music.note.list"][rawValue] }
    public var reaction: String {
        ["电站开始充电，电流沿街角的线路跑了起来。", "信号塔断线，维修员带着工具出发了。", "仓库快满了，纸箱一直堆到了门口。", "存档广场开演，居民们跟着音乐跳起舞。"][rawValue]
    }
    public var resolved: String {
        ["电站结束充电。", "网络恢复，信号塔重新亮起。", "内存压力缓解，仓库腾出了地方。", "音乐停了，广场的舞会散场了。"][rawValue]
    }
}

public enum Supply: Sendable { case unknown, battery, external, charging }
public enum Pressure: Sendable { case normal, warning, critical }

public struct MachineConditions: Equatable, Sendable {
    public var supply: Supply = .unknown
    public var battery: Int?
    public var online: Bool?
    public var pressure: Pressure = .normal
    public var playing = false
    public init() {}
    public var lowBattery: Bool { supply == .battery && (battery ?? 100) <= 15 }
    public func active(_ signal: CitySignal) -> Bool {
        switch signal {
        case .charging: return supply == .charging
        case .offline: return online == false
        case .memory: return pressure != .normal
        case .music: return playing
        }
    }
    public func caption(_ s: CitySignal) -> String {
        switch s {
        case .charging:
            let level = battery.map { " \($0)%" } ?? ""
            switch supply {
            case .charging: return "充电中" + level
            case .external: return "已接电" + level
            case .battery: return "电池" + level
            case .unknown: return "待检测"
            }
        case .offline: return online.map { $0 ? "已联网" : "离线" } ?? "检测中"
        case .memory: return pressure == .normal ? "正常" : (pressure == .critical ? "严重" : "紧张")
        case .music: return playing ? "播放中" : "未检测到"
        }
    }
}

extension Town {
    public var season: Season {
        if seasonChoice != .automatic { return seasonChoice }
        if demo {
            switch demoTime {
            case 0..<12: return .spring
            case 12..<22: return .summer
            case 22..<29: return .autumn
            case 29..<39: return .winter
            case 39..<48: return .autumn
            default: return .spring
            }
        }
        return calendarSeason
    }
    public var weather: Weather {
        if weatherChoice != .automatic { return weatherChoice }
        if demo {
            switch demoTime {
            case 11..<19: return .rain
            case 19..<24: return .storm
            case 29..<38: return .snow
            default: return .clear
            }
        }
        return season.weather(day: dayIndex, quarter: quarterHour)
    }
    public func setCalendar(_ date: Date, calendar: Calendar = .current) {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = calendar.timeZone
        let d = local.dateComponents([.month, .hour, .minute, .second], from: date)
        calendarSeason = Season.forMonth(d.month ?? 4)
        quarterHour = (d.hour ?? 12) * 4 + (d.minute ?? 0) / 15
        dayIndex = local.ordinality(of: .day, in: .era, for: date) ?? 1
        localHour = Double(d.hour ?? 12) + Double(d.minute ?? 0) / 60 + Double(d.second ?? 0) / 3600
        for r in residents where r.history.notes.isEmpty { r.history.remember(.moveIn, day: dayIndex) }
    }
    public func pauseSensors() {
        conditions = MachineConditions()
        syncSignals(silent: true)
    }
    public func setConditions(_ new: MachineConditions) {
        guard conditions != new else { return }
        let becameLow = !conditions.lowBattery && new.lowBattery
        conditions = new
        if becameLow && !demo { record("电量不多啦，总机点亮了红色备用灯。", origin: .system) }
        syncSignals()
    }
    public func previewing(_ signal: CitySignal) -> Bool { (signalsUntil[signal] ?? -1) > elapsed }
    public func preview(_ signal: CitySignal, seconds: Double = 16) {
        signalsUntil[signal] = elapsed + max(0, min(120, seconds))
        syncSignals()
    }
    public func togglePreview(_ signal: CitySignal) {
        preview(signal, seconds: previewing(signal) ? 0 : 16)
    }
    func syncSignals(silent: Bool = false) {
        var next = Set<CitySignal>()
        let time = demoTime
        for signal in CitySignal.allCases {
            let inTour: Bool
            switch signal {
            case .charging: inTour = (4..<13).contains(time)
            case .memory: inTour = (15..<24).contains(time)
            case .offline: inTour = (20..<29).contains(time)
            case .music: inTour = (37..<49).contains(time)
            }
            if previewing(signal) || (demo ? inTour : conditions.active(signal)) { next.insert(signal) }
        }
        let previousManual = manualSignals
        manualSignals = Set(signalsUntil.keys.filter { previewing($0) })
        guard next != activeSignals else { return }
        for signal in CitySignal.allCases where activeSignals.contains(signal) != next.contains(signal) {
            let began = next.contains(signal)
            let source: Origin = previewing(signal) || previousManual.contains(signal) ? .manual : (demo ? .demo : .system)
            if !silent { record(began ? signal.reaction : signal.resolved, origin: source) }
            if began {
                react(to: signal)
            } else {
                for r in residents where r.signal == signal {
                    r.plan([Step(.wave, 1.2, bubble: .check, thought: signal.resolved)])
                }
            }
        }
        activeSignals = next

    }
    func noticeWeather() {
        if weather == .snow {
            let candidates = residents.filter { $0.freeForLeisure && ![Pose.nap, .fish, .reel].contains($0.pose) }
            let park = Stop.parkE.point
            let builder = candidates.min { $0.position.distance(to: park) < $1.position.distance(to: park) }
            builder?.plan([
                .go(.parkE, .run, "下雪啦，找颗胡萝卜去！"),
                Step(.snowman, 9, left: true, bubble: .star, thought: "给雪人戴上我的围巾。"),
            ])
        } else {
            for r in residents where r.buildingSnowman { r.plan([Step(.wave, 1.2, thought: "等下次下雪再见。")]) }
        }
    }

    private func react(to signal: CitySignal) {
        // Never interrupt a delivery, a date, a catch or a nap.
        let staff = residents.filter { $0.freeForLeisure && $0.pose != .nap && $0.pose != .fish && $0.pose != .reel }
        func closest(_ stop: Stop) -> Resident? {
            staff.min { $0.position.distance(to: stop.point) < $1.position.distance(to: stop.point) }
        }
        switch signal {
        case .offline:
            closest(.steps)?.plan(
                [
                    .go(.steps, .run, "信号掉到哪里去了？"),
                    Step(.hammer, 7, left: false, bubble: .wrench, thought: "网线还在，先把天线拧紧。"),
                ], signal: signal)
        case .memory:
            closest(.depot)?.plan(
                [
                    .go(.depot, .run, "仓库还有空位吗？"),
                    Step(.pack, 6, left: true, bubble: .sweat, thought: "把这一箱再往里挤一挤！"),
                ], signal: signal)
        case .charging:
            closest(.terminal)?.plan([.go(.terminal), Step(.cheer, 3, bubble: .star, thought: "来电啦，给总机接上电源。")], signal: signal)
        case .music:
            var remaining = staff
            for stop in [Stop.plazaS, .plazaW, .plazaSE, .westSeat] {
                guard let r = remaining.min(by: { $0.position.distance(to: stop.point) < $1.position.distance(to: stop.point) })
                else { break }
                remaining.removeAll { $0.id == r.id }
                r.plan(
                    [
                        .go(stop, .run, "听到前奏了，快去广场！"),
                        Step(.dance, 8, left: stop.point.x > 288, bubble: .note, thought: "再来一首！"),
                    ], signal: signal)
            }
        }
    }
}
