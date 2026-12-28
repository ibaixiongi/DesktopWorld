import Foundation

/// An authored pedestrian graph. Links run along pavements and crosswalks.
/// Places on the pier and park benches are leaves, never shortcuts across water.
public enum Stop: CaseIterable, Hashable, Sendable {
    case printer, mailbox, gate, west, depot, terminal, steps, north, studio, east
    case plazaN, plazaE, plazaW, plazaS, plazaSE, crossing, factory, bins, laundry
    case parkN, parkGate, swing, blanket, bench, shade, parkE, backBench
    case lake, pier, cart, bank, south, cafe, terrace, cafeGate, stepsE
    case news, chatA, chatB, dateA, dateB, westSeat, quay, sorting, ramp, crosswalk, homeGate
    case coralHouse, mintHouse, honeyHouse
    public var point: Point {
        switch self {
        case .printer: return Point(130, 216)
        case .mailbox: return Point(82, 229)
        case .gate: return Point(118, 232)
        case .west: return Point(150, 189)
        case .crosswalk: return Point(201, 207)
        case .depot: return Point(212, 181)
        case .terminal: return Point(265, 144)
        case .steps: return Point(288, 139)
        case .north: return Point(318, 154)
        case .studio: return Point(376, 178)
        case .stepsE: return Point(390, 179)
        case .east: return Point(416, 202)
        case .plazaN: return Point(281, 168)
        case .plazaE: return Point(352, 202)
        case .plazaW: return Point(224, 202)
        case .plazaS: return Point(288, 235)
        case .plazaSE: return Point(324, 220)
        case .crossing: return Point(385, 218)
        case .factory: return Point(438, 230)
        case .ramp: return Point(427, 222)
        case .sorting: return Point(310, 179)
        case .bins: return Point(463, 240)
        case .laundry: return Point(437, 252)
        case .parkN: return Point(192, 218)
        case .parkGate: return Point(133, 249)
        case .swing: return Point(168, 255)
        case .blanket: return Point(150, 260)
        case .bench: return Point(187, 264)
        case .shade: return Point(207, 253)
        case .parkE: return Point(224, 268)
        case .backBench: return Point(195, 281)
        case .lake: return Point(241, 289)
        case .pier: return Point(264, 286)
        case .cart: return Point(308, 282)
        case .bank: return Point(283, 273)
        case .south: return Point(288, 265)
        case .cafe: return Point(357, 262)
        case .terrace: return Point(386, 280)
        case .cafeGate: return Point(353, 280)
        case .news: return Point(423, 245)
        case .chatA: return Point(266, 226)
        case .chatB: return Point(284, 234)
        case .dateA: return Point(178, 267)
        case .dateB: return Point(197, 274)
        case .westSeat: return Point(248, 246)
        case .quay: return Point(228, 303)
        case .homeGate: return Point(117, 159)
        case .coralHouse: return Point(72, 119)
        case .mintHouse: return Point(100, 105)
        case .honeyHouse: return Point(128, 91)
        }
    }
}

public enum Streets {
    static let links: [[Stop]] = [
        [.west, .homeGate, .coralHouse, .mintHouse, .honeyHouse],
        [
            .mailbox, .gate, .printer, .west, .depot, .terminal, .steps, .north, .studio, .stepsE, .east, .ramp, .factory,
            .bins, .laundry, .news,
        ],
        [.west, .parkN, .plazaW, .depot],
        [.west, .crosswalk, .plazaW, .plazaN, .sorting, .plazaE, .plazaSE, .plazaS, .chatB, .chatA, .plazaW],
        [.terminal, .plazaN, .north], [.studio, .plazaE, .crossing, .east],
        [.crossing, .news, .laundry], [.crossing, .plazaSE, .cafe, .terrace, .cafeGate, .cafe],
        [.gate, .parkGate, .blanket, .bench, .shade, .parkE, .westSeat, .chatA],
        [.swing, .blanket, .backBench, .parkE, .lake, .quay],
        [.parkGate, .swing, .bench], [.parkN, .shade, .westSeat, .south, .plazaSE],
        [.south, .bank, .pier], [.south, .plazaS], [.south, .cart, .cafe],
        [.bank, .cart], [.bank, .lake], [.swing, .dateA, .dateB, .shade], [.cafeGate, .cart],
        [.parkE, .south], [.lake, .pier], [.news, .terrace],
    ]
    private static let graph: [Stop: [Stop]] = {
        var g: [Stop: [Stop]] = [:]
        for path in links {
            for (a, b) in zip(path, path.dropFirst()) {
                g[a, default: []].append(b)
                g[b, default: []].append(a)
            }
        }
        return g
    }()

    private static let paths: [Stop: [Stop: [Stop]]] = {
        var all: [Stop: [Stop: [Stop]]] = [:]
        for start in Stop.allCases {
            var paths = [start: [start]], best = [start: 0.0]
            var waiting = Stop.allCases
            while let current = waiting.min(by: { (best[$0] ?? .infinity) < (best[$1] ?? .infinity) }),
                let d = best[current], let path = paths[current]
            {
                waiting.removeAll { $0 == current }
                for dest in graph[current] ?? [] {
                    let cost = d + current.point.distance(to: dest.point)
                    if cost < (best[dest] ?? .infinity) {
                        best[dest] = cost
                        paths[dest] = path + [dest]
                    }
                }
            }
            all[start] = paths
        }
        return all
    }()
    public static func route(from position: Point, to end: Stop) -> [Point] {
        if position == end.point { return [] }
        let nearest = Stop.allCases.min { position.distance(to: $0.point) < position.distance(to: $1.point) }!
        var points = (paths[nearest]?[end] ?? [end]).map(\.point)
        if points.count > 1 && position.distance(to: points[1]) <= points[0].distance(to: points[1]) {
            points.removeFirst()
        }
        return points.filter { $0 != position }
    }
}
