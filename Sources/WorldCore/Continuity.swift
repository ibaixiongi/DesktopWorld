import Foundation

public enum District: Int, CaseIterable, Identifiable, Sendable {
    case town = 1, turbine, tram, pier, carnival, airship
    public var id: Int { rawValue }
    public var title: String {
        ["云端小镇", "微风电站", "环岛缆车", "星灯港口", "月亮乐园", "飞空邮局"][rawValue - 1]
    }
    public var detail: String {
        [
            "十二扇窗，每扇窗后都有一位邻居。", "风车开始为居民楼供电。", "小缆车在云上街与总机间往返。",
            "灯塔照亮码头，渡船带来新鲜的鱼。", "摩天轮亮起彩灯，夜场也开放。", "邮政飞艇带着远方的信，飞过小镇。",
        ][rawValue - 1]
    }
    public var seconds: Double { [0, 300, 1800, 5400, 14400, 28800][rawValue - 1] }
    public var next: District? { District(rawValue: rawValue + 1) }
    public static func unlocked(after seconds: Double) -> District {
        allCases.last { seconds + 0.000001 >= $0.seconds } ?? .town
    }
    public static func duration(_ seconds: Double) -> String {
        let m = max(0, Int((seconds / 60).rounded(.down)))
        if m < 1 { return "\(max(0,Int(seconds))) 秒" }
        if m < 60 { return "\(m) 分钟" }
        return m % 60 == 0 ? "\(m / 60) 小时" : "\(m/60) 小时 \(m%60) 分钟"
    }
}

/// Units face the south side of the sky bridge. Each profile owns a permanent
/// address, regardless of which job they hold or which room colour is selected.
public struct Residence: Identifiable, Sendable {
    public let id: Int
    public init(_ id: Int) { self.id = min(Profile.all.count - 1, max(0, id)) }
    public var house: Int { id / 4 }
    var entrance: Stop { [Stop.coralHouse, .mintHouse, .honeyHouse][house] }
    public var unit: Int { id % 4 }
    public var name: String {
        [
            "快件阁楼", "绿植小筑", "图纸工坊", "奶油面包房", "花瓣小屋", "温室书房",
            "云朵卧室", "湖畔收藏室", "唱片公寓", "发明工坊", "深夜吧台", "书海阁楼",
        ][id]
    }
    public var address: String { "云上街 \(house+1) 栋 · \(unit<2 ? 2 : 1)0\(1+unit%2) 室" }
    public static func base(_ house: Int) -> Point { Point(71 + house * 28, 111 - house * 14) }
    public var window: Point {
        Self.base(house).offset(7 + (unit % 2) * 12, -27 + (unit / 2) * 13 - (unit % 2) * 6)
    }
    public var habit: String {
        [
            "给明天的纸箱贴上星星贴纸。", "给窗台上的绿萝浇水。", "把新房子的屋顶又改了一稿。", "面包出炉，再偷偷尝一口。",
            "把今天捡到的花瓣夹进信里。", "研究哪种花开得最久。", "裹好小被子，准备睡到自然醒。", "擦干今天钓上来的宝贝。",
            "给明天的广播选一张唱片。", "试着组装一个不会迟到的闹钟。", "在家练习给牛奶打泡。", "按照结局的甜度整理书架。",
        ][id]
    }
}

public enum Keepsake: String, Codable, Sendable, CaseIterable {
    case greeting, coffee, fish, mouse, boot, disk, moveIn, work, concert, snowman, returned
    public var caption: String {
        switch self {
        case .greeting: return "屏幕外的你和我打了招呼。"
        case .coffee: return "收到你送来的咖啡，杯子也留下了。"
        case .fish: return "钓到一条锦鲤，许愿后放回湖里。"
        case .mouse: return "今天钓上来一只湿漉漉的鼠标。"
        case .boot: return "给钓到的雨靴种上薄荷。"
        case .disk: return "捞到了古董软盘，要好好收藏。"
        case .moveIn: return "搬进了自己的小屋，想请你来坐坐。"
        case .work: return "刚完成一单工作，今天也很能干。"
        case .concert: return "在广场跳了一支最喜欢的舞。"
        case .snowman: return "在公园给雪人安上了胡萝卜鼻子。"
        case .returned: return "终于到家啦，窗外的风景真好。"
        }
    }
}

public struct Recollection: Codable, Equatable, Sendable {
    public let day: Int
    public let item: Keepsake
    public func age(on now: Int) -> String {
        let d = max(0, now - min(5_000_000, max(0, day)))
        return d == 0 ? "今天" : (d == 1 ? "昨天" : "\(d) 天前")
    }
}

/// This allowlist is the complete long-lived record. Journal messages,
/// file paths, artist names, process names and sensor states are never stored.
public struct PersonalHistory: Codable, Equatable, Sendable {
    public internal(set) var greetings = 0
    public internal(set) var coffees = 0
    public internal(set) var decor: Int
    public internal(set) var notes: [Recollection] = []
    public internal(set) var lastCoffeeDay: Int?
    public internal(set) var lastGreetingDay: Int?
    init(id: Int) { decor = [1, 2, 3, 0, 0, 2, 3, 1, 0, 1, 1, 2][id] }
    mutating func remember(_ item: Keepsake, day: Int) {
        let note = Recollection(day: day, item: item)
        if notes.first == note { return }
        notes.removeAll { $0 == note }
        notes.insert(note, at: 0)
        if notes.count > 8 { notes.removeLast() }
    }
    mutating func validate() {
        greetings = min(100_000_000, max(0, greetings))
        coffees = min(100_000_000, max(0, coffees))
        decor = min(3, max(0, decor))
        notes = Array(notes.prefix(8))
    }
}

public struct CityArchive: Codable, Equatable, Sendable {
    struct ResidentData: Codable, Equatable, Sendable {
        var id: Int
        var completed: Int
        var catches: Int
        var energy: Double
        var happiness: Double
        var bonds: [Int: Int]
        var history: PersonalHistory
        var coffeeWait: Double
    }
    public var schema = 1
    public var activeSeconds: Double
    var people: [ResidentData]
    var savedAt: Date
}

extension Town {
    public var district: District { District.unlocked(after: activeSeconds) }
    public var constructionProgress: Double {
        guard let next = district.next else { return 1 }
        return min(1, max(0, (activeSeconds - district.seconds) / (next.seconds - district.seconds)))
    }
    public var shownDistrict: District {
        if let previewDistrict { return previewDistrict }
        if demo {
            return District(rawValue: min(6, 1 + Int(demoTime / 9))) ?? .town
        }
        return district
    }
    public func preview(_ district: District?) {
        previewDistrict = district
        previewEnds = elapsed + 18
    }
    func advanceProgress(_ dt: Double) {
        guard !demo && !systemIdle && dt.isFinite && dt > 0 else { return }
        let before = activeSeconds
        activeSeconds += dt
        if activeSeconds + 0.000001 >= nextUnlock {
            let opened = district
            nextUnlock = opened.next?.seconds ?? .infinity
            if opened != District.unlocked(after: before) {
                grandOpening = elapsed
                record("新地标开放了！「\(opened.title)」", origin: .town)
            }
        }
    }
    public func archive(now: Date = Date()) -> CityArchive {
        CityArchive(
            activeSeconds: activeSeconds,
            people: residents.map { r in
                CityArchive.ResidentData(
                    id: r.id, completed: r.completed, catches: r.catches, energy: r.energy, happiness: r.happiness,
                    bonds: r.bonds, history: r.history, coffeeWait: r.coffeeWait)
            }, savedAt: now)
    }
    public func restore(_ save: CityArchive, now: Date = Date()) {
        guard save.schema == 1 else { return }
        activeSeconds = min(3_153_600_000, max(0, save.activeSeconds))
        nextUnlock = district.next?.seconds ?? .infinity
        let away = max(0, now.timeIntervalSince(save.savedAt))
        for data in save.people where residents.indices.contains(data.id) {
            residents[data.id].restore(data, away: away)
        }
        record("欢迎回家，云上街的灯一直为你留着。", origin: .town)
    }
    public func redecorate(_ id: Int, color: Int) {
        guard residents.indices.contains(id), (0..<4).contains(color) else { return }
        residents[id].history.decor = color
    }
    @discardableResult public func sendHome(_ id: Int) -> Bool {
        guard residents.indices.contains(id) else { return false }
        let r = residents[id]
        guard r.canGoHome else { return false }
        r.returnHome(for: 32)
        record(r.profile.name + "正沿着天桥回家。", origin: .town, resident: id)
        return true
    }
}

extension Resident {
    public var home: Residence { Residence(id) }
    public var indoors: Bool { pose == .home }
    public var cityPoint: Point { indoors ? home.window : position }
    public var onWayHome: Bool { destination == home.entrance && !indoors }
    public var canGoHome: Bool { available && !onWayHome && !indoors }
    func returnHome(for duration: Double) {
        plan([.go(home.entrance, .walk, "回家的路上，要不要买点面包？"), Step(.home, duration, thought: home.habit)])
    }
}
