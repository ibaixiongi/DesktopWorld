import Foundation

public enum Temperament: String, Sendable {
    case brisk = "急性子", dreamer = "爱幻想", curious = "好奇心旺盛", sleepy = "慢半拍"
    case romantic = "浪漫派", shy = "慢热", cheerful = "乐天派", foodie = "美食家"
    case precise = "一丝不苟", playful = "爱恶作剧", nightOwl = "夜猫子", bookish = "书迷"
    var stride: Double {
        switch self {
        case .brisk, .cheerful, .playful: return 31
        case .dreamer, .sleepy, .shy: return 22
        default: return 26
        }
    }
}

public struct Profile: Sendable, Identifiable {
    public let id: Int
    public let name: String
    public let role: String
    public let trait: Temperament
    public let catchphrase: String
    let start: Stop
    init(_ id: Int, _ name: String, _ role: String, _ trait: Temperament, _ start: Stop, _ catchphrase: String) {
        self.id = id
        self.name = name
        self.role = role
        self.trait = trait
        self.start = start
        self.catchphrase = catchphrase
    }
    public static let all = [
        Profile(0, "阿速", "快递员", .brisk, .printer, "我能在进度条前面跑完！"),
        Profile(1, "豆芽", "回收员", .cheerful, .sorting, "说不定能从废纸里捡到一首诗。"),
        Profile(2, "小满", "建造师", .precise, .studio, "再往左一像素，完美。"),
        Profile(3, "泡芙", "仓管员", .foodie, .depot, "这个包裹闻起来像黄油曲奇。"),
        Profile(4, "桃子", "花艺师", .romantic, .dateA, "今天的花瓣正好够写一封信。"),
        Profile(5, "青禾", "园丁", .shy, .dateB, "要是她问起，我就说是顺路。"),
        Profile(6, "阿困", "值班员", .sleepy, .blanket, "眼皮正在安装更新，请稍候。"),
        Profile(7, "小渔", "水管工", .dreamer, .pier, "湖里会不会有会游泳的文件？"),
        Profile(8, "米粒", "广播员", .playful, .chatA, "听说总机的笑脸是画上去的？"),
        Profile(9, "阿瓦", "修理工", .curious, .chatB, "昨晚我数过，它真的会眨眼。"),
        Profile(10, "栗子", "咖啡师", .nightOwl, .terrace, "深夜也有热牛奶，不加班也能喝。"),
        Profile(11, "书签", "档案员", .bookish, .terminal, "有些故事值得多存一份。"),
    ]
}

public enum Pose: String, CaseIterable, Sendable {
    case home = "居家休息", snowman = "堆雪人"
    case stand = "发呆", walk = "散步", run = "赶路", carry = "搬纸箱", collect = "收垃圾"
    case haul = "推回收车", hammer = "盖房子", pack = "打包", wave = "打招呼", cheer = "庆祝"
    case nap = "打盹", fish = "摸鱼", reel = "收竿", read = "读书", sip = "喝咖啡", chat = "闲聊"
    case romance = "约会", dance = "哼歌", watch = "看风景"
    public var walking: Bool { self == .walk || self == .run || self == .carry || self == .haul }
    public var working: Bool {
        [.run, .carry, .haul, .collect, .hammer, .pack].contains(self)
    }
}
public enum Bubble: String, CaseIterable, Sendable {
    case heart, note, exclamation, idea, zzz, speech, cloud, sweat, check, dots, fish, angry, coffee, star, wrench
}
public enum Mood: String, Sendable {
    case drowsy = "犯困", excited = "兴高采烈", content = "悠闲", focused = "专心", glum = "有点烦", sweet = "心动"
}
public enum Catch: String, CaseIterable, Sendable {
    case fish = "一条锦鲤", mouse = "一只进水的鼠标", boot = "一只旧雨靴", disk = "一张古董软盘"
    var reaction: String {
        switch self {
        case .fish: return "许个愿，再把它放回去。"
        case .mouse: return "难怪指针有时候会漂。"
        case .boot: return "再钓一只就能穿了。"
        case .disk: return "这是不是传说中的存档？"
        }
    }
}
struct Step {
    let pose: Pose
    let duration: Double
    let target: Stop?
    let facingLeft: Bool?
    let bubble: Bubble?
    let thought: String?
    init(
        _ pose: Pose, _ duration: Double = 0, to target: Stop? = nil,
        left: Bool? = nil, bubble: Bubble? = nil, thought: String? = nil
    ) {
        self.pose = pose
        self.duration = duration
        self.target = target
        self.facingLeft = left
        self.bubble = bubble
        self.thought = thought
    }
    static func go(_ target: Stop, _ pose: Pose = .walk, _ thought: String? = nil) -> Step {
        Step(pose, to: target, thought: thought)
    }
}

/// A resident owns their itinerary, physical state and social memory. Movement
/// uses fractional travel distance, so rounding only happens when placing pixels.
public final class Resident: Identifiable {
    public internal(set) var history: PersonalHistory
    public let profile: Profile
    public var id: Int { profile.id }
    public private(set) var position: Point
    public private(set) var facingLeft = false
    public private(set) var pose: Pose = .stand
    public private(set) var poseTime = 0.0
    public private(set) var bubble: Bubble?
    public private(set) var energy: Double
    public internal(set) var happiness: Double
    public internal(set) var bonds: [Int: Int] = [:]
    public internal(set) var partner: Int?
    public internal(set) var job: EventKind?
    public internal(set) var completed = 0
    public internal(set) var catches = 0
    public var prize: Catch { Catch.allCases[(catches + 1) % Catch.allCases.count] }
    public var mood: Mood {
        if pose == .romance { return .sweet }
        if pose == .nap || energy < 0.18 { return .drowsy }
        if pose.working { return .focused }
        if happiness < 0.36 { return .glum }
        return happiness > 0.78 ? .excited : .content
    }
    public var thought: String { reply?.text ?? (pose == .reel ? prize.reaction : currentThought ?? profile.catchphrase) }
    public var activity: String {
        if signal == .offline && pose == .hammer { return "检修信号塔" }
        if signal == .music && pose == .dance { return "跳舞" }
        if let partner, pose == .romance || pose == .chat { return "和" + Profile.all[partner].name + pose.rawValue }
        return visiblePose.rawValue
    }
    var signal: CitySignal?
    var buildingSnowman = false
    var freeForLeisure: Bool { available && (finished || (signal == nil && !buildingSnowman)) }
    var reply: Reply?
    public private(set) var coffeeWait = 0.0
    var destination: Stop?
    var available: Bool { job == nil && partner == nil && !onWayHome && (!indoors || finished) }
    var finished: Bool { steps.isEmpty && remaining <= 0 && path.isEmpty }
    private var steps = [Step]()
    private var currentThought: String?
    private var path = [Point]()
    private var origin = Point.zero
    private var traveled = 0.0
    private var remaining = 0.0
    init(_ profile: Profile) {
        self.profile = profile
        self.history = PersonalHistory(id: profile.id)
        self.position = profile.start.point
        self.energy = 0.55 + 0.04 * Double(profile.id % 9)
        self.happiness = 0.59 + 0.05 * Double(profile.id % 6)
    }
    func restore(_ saved: CityArchive.ResidentData, away: Double) {
        history = saved.history
        history.validate()
        energy = max(0, min(1, saved.energy + min(1, away / 28_800)))
        happiness = max(0.12, min(1, saved.happiness))
        completed = min(100_000_000, max(0, saved.completed))
        catches = min(100_000_000, max(0, saved.catches))
        coffeeWait = max(0, min(30, saved.coffeeWait - away))
        bonds = saved.bonds.filter { Profile.all.indices.contains($0.key) && $0.key != id && $0.value > 0 }
            .mapValues { min(100_000_000, $0) }
    }

    func fish(for time: Double) {
        plan([
            .go(.pier), Step(.fish, time, left: false, bubble: .fish, thought: "再等一会儿，大鱼就上钩了。"),
            Step(.reel, 2.8, left: false, bubble: .exclamation),
        ])
    }

    func plan(_ steps: [Step], job: EventKind? = nil, partner: Int? = nil, signal: CitySignal? = nil) {
        self.signal = signal
        buildingSnowman = steps.contains { $0.pose == .snowman }
        self.job = job
        self.partner = partner
        self.steps = steps
        self.destination = steps.compactMap(\.target).last
        next()
    }

    private func next() {
        traveled = 0
        path.removeAll(keepingCapacity: true)
        remaining = 0
        while !steps.isEmpty {
            let step = steps.removeFirst()
            pose = step.pose
            poseTime = 0
            bubble = step.bubble
            currentThought = step.thought
            if let left = step.facingLeft { facingLeft = left }
            if let target = step.target {
                path = Streets.route(from: position, to: target)
                if path.isEmpty { continue }
                origin = position
                facingLeft = (path.first?.x ?? position.x) < position.x
            } else {
                remaining = step.duration
            }
            return
        }
    }

    func accept(_ answer: Reply) {
        if answer.action == .coffee {
            coffeeWait = 30
            energy = min(1, energy + 0.18)
            happiness = min(1, happiness + 0.09)
        } else if reply?.action != .greet {
            happiness = min(1, happiness + 0.035)
        }
        reply = answer
    }
    func advance(_ delta: Double, congestion: Double, hour: Double) {
        if coffeeWait > 0 { coffeeWait = max(0, coffeeWait - delta) }
        if let previous = reply {
            if previous.remaining <= delta { reply = nil } else { reply?.remaining -= delta }
        }
        poseTime += delta
        let nocturnal = profile.trait == .nightOwl
        let night = (hour >= 22 || hour < 6) != nocturnal
        let cost = pose.working ? 0.013 : (pose.walking ? 0.005 : 0.001)
        let rested = pose == .nap || pose == .home ? 0.041 : (pose == .sip || pose == .read ? 0.009 : 0)
        energy = max(0, min(1, energy + delta * (rested - cost * (night ? 1.7 : 1))))
        let social = pose == .chat || pose == .romance || pose == .dance
        let change = (social ? 0.013 : 0) - congestion * 0.009 - (energy < 0.2 ? 0.006 : 0)
        happiness = max(0.12, min(1, happiness + delta * (change + (0.66 - happiness) * 0.008)))
        if !path.isEmpty {
            var speed = profile.trait.stride
            if pose == .carry || pose == .haul { speed *= 0.84 }
            if pose == .run { speed *= 1.55 }
            speed *= 0.89 + energy * 0.16
            traveled += speed * delta * (1 - 0.19 * congestion)
            while let target = path.first {
                let total = origin.distance(to: target)
                if target.x != origin.x { facingLeft = target.x < origin.x }
                if traveled < total {
                    position = origin.lerp(to: target, traveled / total)
                    break
                }
                position = target
                origin = target
                traveled -= total
                path.removeFirst()
            }
        } else {
            remaining = max(0, remaining - delta)
        }
        if path.isEmpty && remaining == 0 && !steps.isEmpty { next() }
    }
}
