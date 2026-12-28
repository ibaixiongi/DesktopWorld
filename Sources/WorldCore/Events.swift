import Foundation

public enum EventKind: String, CaseIterable, Sendable {
    case copy = "复制文件", trash = "删除文件", download = "下载完成"
    case launch = "打开应用", cpu = "CPU 繁忙", idle = "放个小假"
    public var headline: String {
        switch self {
        case .copy: return "复印社打包了一份副本"
        case .trash: return "回收车出发去处理厂"
        case .download: return "云朵货车带着包裹进城"
        case .launch: return "应用工地开工"
        case .cpu: return "早高峰来了，路口堵车啦"
        case .idle: return "工间休息，去湖边摸鱼"
        }
    }
    public var explanation: String {
        switch self {
        case .copy: return "居民从复印社把副本搬到总机"
        case .trash: return "清洁工推车把废料运到回收厂"
        case .download: return "货车穿过街区，在蓝色仓库卸货"
        case .launch: return "吊车为刚打开的应用建造新楼"
        case .cpu: return "车流挤满路口，总机开始冒汗"
        case .idle: return "居民聊天、约会、打盹或钓鱼"
        }
    }
}

public enum Origin: String, Sendable { case system = "实况", demo = "演示", manual = "手动", town = "居民" }

public struct WorldEvent: Equatable, Sendable {
    public let kind: EventKind
    public var origin: Origin
    public var appName: String?
    public var badge: AppBadge?
    public var count: Int
    public init(
        _ kind: EventKind, from origin: Origin = .manual, appName: String? = nil,
        badge: AppBadge? = nil, count: Int = 1
    ) {
        self.kind = kind
        self.origin = origin
        self.appName = appName.map { String($0.prefix(48)) }
        self.badge = badge
        self.count = max(1, count)
    }
    public var headline: String {
        if kind == .launch, let appName { return "正在搭建「\(appName)」" }
        if count > 1 { return "\(kind.headline) × \(count)" }
        return kind.headline
    }
}

public struct JournalEntry: Identifiable, Sendable {
    public let id: Int
    public let time: Double
    public let message: String
    public let event: EventKind?
    public let origin: Origin
    public let residentID: Int?
}

public enum SkyChoice: String, CaseIterable, Sendable, Codable {
    case automatic = "自动", day = "白天", sunset = "黄昏", night = "夜晚"
    public var hour: Double? {
        switch self {
        case .automatic: return nil
        case .day: return 11.5
        case .sunset: return 18.6
        case .night: return 22.5
        }
    }
}

public struct Vehicle: Sendable {
    public let id: Int
    public let position: Point
    public let left: Bool
    public let uphill: Bool
    public let type: Int
    public let cargo: Bool
    public let rolling: Bool
    public let opacity: Double
}

extension Town {
    public var truck: Vehicle? {
        guard let start = deliveryStart else { return nil }
        let t = elapsed - start
        let p = [
            Point(476, 248), Point(384, 202), Point(288, 154), Point(226, 185),
            Point(226, 185), Point(193, 202), Point(101, 248),
        ]
        let times = [0.0, 1.95, 4.0, 5.35, 7.9, 8.8, 10.95]
        guard let i = (0..<(times.count - 1)).first(where: { t >= times[$0] && t < times[$0 + 1] })
        else { return nil }
        let f = (t - times[i]) / (times[i + 1] - times[i])
        let location = p[i].lerp(to: p[i + 1], f)
        return Vehicle(
            id: 99, position: location, left: true, uphill: i <= 1, type: 6, cargo: t < 6.7, rolling: i != 3,
            opacity: min(1, t * 3.5, (10.95 - t) * 3.5))
    }
    public var vehicles: [Vehicle] {
        let length = 416.0
        let styles = [0, 2, 4, 1, 3, 5, 1, 0, 4, 2, 3, 4, 1, 5, 0, 2]
        var frames: [Vehicle] = []
        // Four vehicles circulate normally. Cars join the queue at fixed gaps
        // so no car overtakes another as CPU pressure builds and recedes.
        for i in 0..<16 {
            let permanent = i % 4 == 0
            var opacity = permanent ? 1.0 : min(1, max(0, (congestion - Double((i * 7) % 11) * 0.07) * 3.5))
            if opacity < 0.02 { continue }
            let dist = (mileage + Double(i) * 26).truncatingRemainder(dividingBy: length)
            // The queue leaves a gap at the busy west pedestrian crossing.
            let clearance = min(1, max(0, (abs(dist - 312) - 11) / 15))
            opacity *= 1 - congestion * (1 - clearance)
            if opacity < 0.02 { continue }
            let k = Int(dist) / 104
            let f = dist.truncatingRemainder(dividingBy: 104) / 104
            let v = [Point(288, 150), Point(392, 202), Point(288, 254), Point(184, 202), Point(288, 150)]
            let pos = v[k].lerp(to: v[k + 1], f)
            if let truck, truck.position.distance(to: pos) < 27 { continue }
            frames.append(
                Vehicle(
                    id: i, position: pos, left: k == 1 || k == 2, uphill: k > 1,
                    type: styles[i], cargo: false, rolling: congestion < 0.7, opacity: opacity))
        }
        if let truck { frames.append(truck) }
        return frames
    }
}
