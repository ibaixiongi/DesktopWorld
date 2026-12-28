extension Town {
    func introduce(_ x: Int, _ y: Int, romance: Bool) {
        let a = residents[x], b = residents[y]
        guard x != y && a.available && b.available else { return }
        let u: Stop = romance ? .dateA : .chatA, v: Stop = romance ? .dateB : .chatB
        guard !social.contains(where: { $0.romance == romance }) else { return }
        social.append(Social(a: x, b: y, romance: romance))
        for (r, target, other) in [(a, u, b), (b, v, a)] {
            r.plan(
                [.go(target, .walk, "和\(other.profile.name)约好了见面。"), Step(.watch, 0.05, left: r.id == y)],
                partner: other.id)
            r.destination = target
        }
    }
    func progressSocial() {
        for i in social.indices.reversed() {
            let pair = social[i]
            let a = residents[pair.a], b = residents[pair.b]
            if !a.finished || !b.finished { continue }
            if !pair.talking {
                let time = Double(seed.int(6...12))
                social[i].talking = true
                let pose: Pose = pair.romance ? .romance : .chat
                let lines =
                    pair.romance
                    ? [
                        ("花好像开了。", "明年也一起看吧。"), ("等到路灯亮了再回去。", "那我希望今天长一点。"),
                        ("我带了两杯热可可。", "我带了两把伞。"),
                    ]
                    : [
                        ("听说今天有一车新文件。", "最好有零食。"), ("昨晚我梦见自己飞出了屏幕！", "那边也要上班吗？"),
                        ("总机眨眼的时候，你眨吗？", "我都偷偷跟它比赛。"),
                    ]
                let line = seed.pick(lines)
                for (r, other, second) in [(a, b, false), (b, a, true)] {
                    let speaker = second ? line.1 : line.0
                    let symbol: Bubble = pair.romance ? .heart : (second ? .idea : .speech)
                    let gap = second ? time * 0.4 : time * 0.6
                    let first = Step(pose, gap, left: second, bubble: second ? nil : symbol, thought: speaker)
                    let reply = Step(pose, time - gap, left: second, bubble: second ? symbol : nil, thought: speaker)
                    r.plan([first, reply], partner: other.id)
                    r.destination = pair.romance ? (second ? .dateB : .dateA) : (second ? .chatB : .chatA)
                    r.bonds[other.id, default: 0] += pair.romance ? 2 : 1
                }
                if elapsed > 1 {
                    record(
                        a.profile.name + "和" + b.profile.name + (pair.romance ? "在湖边约会。" : "在喷泉旁聊了起来。"),
                        origin: .town, resident: a.id)
                }
            } else {
                social.remove(at: i)
                a.partner = nil
                b.partner = nil
                a.destination = nil
                b.destination = nil
            }
        }
    }

    func trySocial() {
        nextSocial = elapsed + Double(seed.int(isResting ? 4...7 : 9...17))
        let free = residents.filter { $0.freeForLeisure && $0.energy > 0.23 && $0.pose != .nap && $0.pose != .fish }
        guard free.count >= 3 else { return }
        let occupied = social.contains { $0.romance }
        if !occupied && residents[4].freeForLeisure && residents[5].freeForLeisure && (isResting || seed.int(0...2) == 0) {
            introduce(4, 5, romance: true)
        } else {
            let first = seed.pick(free)
            let friends = free.filter { $0.id != first.id }
            let closest = friends.max { (first.bonds[$0.id] ?? 0) < (first.bonds[$1.id] ?? 0) }!
            let other = seed.int(0...2) == 0 ? closest : seed.pick(friends)
            let romantic = !occupied && (first.bonds[other.id] ?? 0) >= 3 && seed.int(0...2) == 0
            introduce(first.id, other.id, romance: romantic)
        }
    }
    func sendOnBreak() {
        if !social.contains(where: { $0.romance }) {
            let available = residents.filter(\.freeForLeisure).sorted { a, b in
                let favorites = [4, 5, 8, 9]
                return (favorites.firstIndex(of: a.id) ?? 99) < (favorites.firstIndex(of: b.id) ?? 99)
            }
            if available.count >= 2 { introduce(available[0].id, available[1].id, romance: true) }
        }
        if !social.contains(where: { !$0.romance }) {
            let group = residents.filter { $0.freeForLeisure && $0.id != 6 && $0.id != 7 }
            if group.count >= 2 { introduce(group[0].id, group[1].id, romance: false) }
        }
        for r in residents where r.freeForLeisure {
            switch r.id {
            case 7: r.fish(for: 10)
            case 6: r.plan([.go(.blanket), Step(.nap, 18, left: true, bubble: .zzz, thought: "再睡五分钟……")])
            default: planLife(r)
            }
        }
    }
    func planLife(_ r: Resident) {
        let otherStops = Set(residents.filter { $0 !== r }.compactMap(\.destination))
        func open(_ places: [Stop]) -> Stop {
            let possible = places.filter { !otherStops.contains($0) && $0.point != r.position }
            if !possible.isEmpty { return seed.pick(possible) }
            let spare = places.filter { !otherStops.contains($0) }
            return spare.first ?? .south
        }
        let night = hour < 6 || hour >= 22
        let duration = Double(seed.int(isResting ? 8...16 : 4...11))
        let roll = seed.int(0...99)
        if !r.indoors && !r.onWayHome && r.profile.trait != .nightOwl
            && ((night && roll < 40) || (weather.wet && roll < 13) || r.energy < 0.14)
            && residents.filter({ $0.indoors || $0.onWayHome }).count < 3
        {
            r.returnHome(for: duration + 12)
            return
        }
        if weather == .snow && !otherStops.contains(.parkE) && roll < 60 {
            r.plan([.go(.parkE), Step(.snowman, 9, left: true, bubble: .star, thought: "拿两颗纽扣，就能给它装上眼睛！")])
            return
        }
        if activeSignals.contains(.music) && roll < 48 && r.energy > 0.28 {
            let target = open([.plazaS, .plazaW, .plazaSE, .westSeat])
            r.plan(
                [
                    .go(target, .run, "广场还在放歌。"),
                    Step(.dance, 7, left: target.point.x > 288, bubble: .note, thought: "这首歌的副歌我会！"),
                ], signal: .music)
            return
        }
        let wantsNap =
            r.energy < 0.24 || (night && r.profile.trait != .nightOwl && roll < 21)
            || (r.profile.trait == .sleepy && roll < 65)
        let sleepingSpots: [Stop] = r.id == 6 ? [.blanket, .shade] : [.shade, .bench, .backBench]
        if wantsNap, let place = sleepingSpots.first(where: { !otherStops.contains($0) }) {
            r.plan([.go(place), Step(.nap, duration + 7, left: roll % 2 == 0, bubble: .zzz, thought: "嘘，我在做一个很长的梦。")])
            return
        }
        if !otherStops.contains(.pier) && (r.id == 7 || (isResting && roll < 30)) {
            r.fish(for: duration + 6)
            return
        }
        if !isResting && roll < 32 && r.id < 4 {
            let start = r.profile.start
            let work: [Pose] = [.pack, .watch, .watch, .pack]
            r.plan([.go(start), Step(work[r.id], duration, left: r.id == 0)])
            return
        }
        let lovesCoffee = [Temperament.foodie, .nightOwl].contains(r.profile.trait)
        if (hour > 11 && hour < 14 && roll < 37) || (lovesCoffee && roll < 65) || roll < 15 {
            let dest = open([.terrace, .cafe, .news, .cafeGate, .cart])
            r.plan([.go(dest), Step(.sip, duration, left: roll % 2 == 0, bubble: .coffee, thought: "杯底还有一颗珍珠。")])
        } else if r.profile.trait == .bookish || r.profile.trait == .shy || roll < 31 {
            r.plan([
                .go(open([.westSeat, .bench, .shade, .swing, .quay, .mailbox])),
                Step(.read, duration, left: roll % 2 == 1, thought: "这一页读完就回去。"),
            ])
        } else if r.profile.trait == .playful || roll < 53 {
            r.plan([
                .go(open([.gate, .plazaW, .plazaE, .parkGate, .south, .crossing, .bank, .stepsE])),
                Step(.dance, duration, left: roll % 2 == 1, bubble: .note),
            ])
        } else {
            let dest = open([
                .terminal, .gate, .mailbox, .news, .bins, .plazaN, .plazaW, .plazaE,
                .parkE, .lake, .crossing, .quay, .stepsE, .studio, .north, .depot, .cafeGate,
            ])
            r.plan([
                .go(dest),
                Step(
                    roll > 81 ? .wave : .watch, duration, left: roll % 2 == 0,
                    bubble: roll > 86 ? .dots : nil),
            ])
        }
    }
}
