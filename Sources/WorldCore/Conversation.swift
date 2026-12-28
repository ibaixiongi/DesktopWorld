import Foundation

public enum VisitorAction: String, Sendable {
    case greet = "打个招呼"
    case coffee = "送杯咖啡"
}

/// A reply is a brief visual layer over the resident's current activity. A hand
/// on a hammer, a parcel or a fishing rod should stay where it is.
struct Reply {
    let text: String
    let icon: Bubble
    let action: VisitorAction
    var remaining = 4.2
}

extension Resident {
    public var responseIcon: Bubble? { reply?.icon }
    public var responseTime: Double { reply.map { 4.2 - $0.remaining } ?? 0 }
    public var visiblePose: Pose {
        guard let reply, responseTime < 2.6, job == nil, partner == nil,
            [.stand, .read, .watch, .dance, .wave, .sip].contains(pose)
        else { return pose }
        return reply.action == .coffee ? .sip : .wave
    }
    fileprivate func answer(_ action: VisitorAction) -> Reply {
        func say(_ text: String, _ symbol: Bubble) -> Reply { Reply(text: text, icon: symbol, action: action) }
        if pose == .nap {
            return action == .coffee ? say("好香……先帮我放在枕边吧。", .heart) : say("呼……你也来我梦里散步吗？", .zzz)
        }
        if action == .coffee {
            if job == .copy { return say("谢谢！千万别洒到原件上。", .coffee) }
            if job == .trash { return say("好喝！空杯子我顺路回收。", .coffee) }
            if job == .launch { return say("这层楼就用你的名字命名！", .heart) }
            if job == .download { return say("清点完毕，额外收到一杯爱心咖啡。", .heart) }
            if pose == .romance { return say("可以再给我一根吸管吗？", .heart) }
            if pose == .fish || pose == .reel { return say("差点把浮漂当成了方糖。", .coffee) }
            switch profile.trait {
            case .foodie: return say("有一股烤榛子的香气！", .coffee)
            case .nightOwl: return say("平时都是我给别人煮的呢。", .heart)
            case .bookish: return say("帮我压住书页，我尝一口。", .coffee)
            case .sleepy: return say("咦？这杯好像是低因的。", .dots)
            default: return say("谢谢你！杯口的拉花是小电脑耶。", .coffee)
            }
        }
        switch profile.trait {
        case .brisk: return say("嗨！等我跑完这趟就来。", .note)
        case .dreamer: return say("别出声，水里的你也在挥手！", .fish)
        case .curious: return say("你是怎么钻进这块屏幕的？", .idea)
        case .sleepy: return say("早呀……现在几点了？", .dots)
        case .romantic: return say("送你一片刚接住的花瓣。", .heart)
        case .shy: return say("你、你好。刚才我也想打招呼。", .heart)
        case .cheerful: return say("今天的不开心也交给我回收吧！", .star)
        case .foodie: return say("来得正好，分你半块曲奇。", .heart)
        case .precise: return say("收到！挥手角度刚好四十五度。", .check)
        case .playful: return say("全城广播！屏幕外有人在偷看。", .note)
        case .nightOwl: return say("今天也把窗口那桌留给你了。", .coffee)
        case .bookish: return say("你好，今天读到第几页了？", .speech)
        }
    }
}

extension Town {
    @discardableResult
    public func visit(_ id: Int, action: VisitorAction) -> Bool {
        guard residents.indices.contains(id) else { return false }
        let resident = residents[id]
        guard action != .coffee || resident.coffeeWait == 0 else { return false }
        var answer = resident.answer(action)
        if action == .greet && resident.pose != .nap && resident.job == nil {
            if resident.history.lastCoffeeDay == dayIndex - 1 && resident.history.lastGreetingDay != dayIndex {
                answer = Reply(text: "昨天的咖啡很好喝！我把杯子摆在家里了。", icon: .coffee, action: .greet)
            } else if resident.history.greetings > 0 && resident.history.lastGreetingDay != dayIndex {
                answer = Reply(text: "又见面啦！欢迎回来，老朋友。", icon: .heart, action: .greet)
            } else if resident.indoors {
                answer = Reply(text: "快进来坐坐，我给你留了靠窗的位置。", icon: .heart, action: .greet)
            }
        }
        let repeated = resident.reply?.action == action
        resident.accept(answer)
        if !repeated {
            if action == .coffee {
                resident.history.coffees += 1
                resident.history.lastCoffeeDay = dayIndex
            } else {
                resident.history.greetings += 1
                resident.history.lastGreetingDay = dayIndex
            }
            resident.history.remember(action == .greet ? .greeting : .coffee, day: dayIndex)
            let line = action == .greet ? "回应了你的招呼。" : "收到了你送的咖啡。"
            let caption = resident.pose == .nap && action == .greet ? "在梦里听见你打招呼。" : line
            record(resident.profile.name + caption, origin: .manual, resident: id)
        }
        return true
    }
}
