import MacSignals
import SwiftUI
import WorldArt
import WorldCore

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255, opacity: 1)
    }
}
enum ConsoleInk {
    static let navy = Color(hex: 0x243553)
    static let muted = Color(hex: 0x56657b)
    static let jade = Color(hex: 0x167863)
    static let sea = Color(hex: 0xbee5d3)
    static let amber = Color(hex: 0xffcd62)
    static let paper = Color(hex: 0xfffcf1)
    static let edge = Color(hex: 0xdad7c5)
    static let light = Color(hex: 0xf3efdf)
    static let red = Color(hex: 0xb64942)
}

enum Illustrations {
    static let panorama: [SkyChoice: CGImage] = Dictionary(
        uniqueKeysWithValues: [SkyChoice.day, .sunset, .night].map { ($0, CityArt.panorama($0)) })
    static let actions = Dictionary(uniqueKeysWithValues: EventKind.allCases.map { ($0, CityArt.eventIcon($0)) })
    static let avatars = Profile.all.map { CityArt.portrait($0.id) }
    static let app = CityArt.icon()
    static let signals = Dictionary(uniqueKeysWithValues: CitySignal.allCases.map { ($0, CityArt.signal($0)) })
    static let districts = Dictionary(uniqueKeysWithValues: District.allCases.map { ($0, CityArt.landmark($0)) })
}
func pixelImage(_ cg: CGImage, _ w: CGFloat, _ h: CGFloat) -> some View {
    Image(decorative: cg, scale: 1).interpolation(.none).resizable().frame(width: w, height: h)
}

struct KeycapStyle: ButtonStyle {
    var fill: Color = ConsoleInk.light
    var edge: Color = ConsoleInk.edge
    var depth: CGFloat = 2
    func makeBody(configuration: Configuration) -> some View {
        let offset = configuration.isPressed ? depth : 0
        configuration.label
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(edge, lineWidth: 1))
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(edge).offset(y: depth - offset))
            .offset(y: offset)
            .contentShape(Rectangle())
    }
}

struct WelcomeHint: View {
    let shortcut: String
    var body: some View {
        HStack(spacing: 9) {
            pixelImage(Illustrations.app, 46, 46)
            VStack(alignment: .leading, spacing: 4) {
                Text("桌面背后的世界").font(.system(size: 15, weight: .bold))
                Text("悬停可移动或退出 · \(shortcut) 显隐")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(ConsoleInk.muted)
            }
        }
        .foregroundStyle(ConsoleInk.navy).frame(width: 278, height: 68)
        .background(ConsoleInk.paper).clipShape(RoundedRectangle(cornerRadius: 17))
    }
}

struct ConsoleView: View {
    static let width: CGFloat = 384
    static let height: CGFloat = 528
    @ObservedObject var model: Controller
    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                switch model.page {
                case .city: dashboard
                case .settings: SettingsView(model: model)
                case .residents: ResidentsView(model: model)
                case .home: HomeView(model: model)
                case .world: WorldView(model: model)
                case .growth: GrowthView(model: model)
                case .sources: SourcesView(model: model)
                case .journal: HistoryView(model: model)
                case .landmark: LandmarkView(model: model)
                }
            }
            .frame(width: Self.width, height: 360, alignment: .topLeading)
            tabs
        }
        .frame(width: Self.width, height: Self.height)
        .foregroundStyle(ConsoleInk.navy)
        .font(.system(size: 13, weight: .medium, design: .rounded))
        .tint(ConsoleInk.jade)
        .background(ConsoleInk.paper)
        .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 19, style: .continuous).strokeBorder(ConsoleInk.navy.opacity(0.5), lineWidth: 1)
        )
        .buttonStyle(.plain)
        .environment(\.colorScheme, .light)
    }
    private var header: some View {
        let sky = model.displayedSky
        return ZStack(alignment: .leading) {
            pixelImage(Illustrations.panorama[sky]!, 384, 112)
            VStack(alignment: .leading, spacing: 8) {
                Text("桌面背后的世界").font(.system(size: 23, weight: .heavy, design: .rounded))
                HStack(spacing: 6) {
                    Image(
                        systemName: model.world.weather != .clear
                            ? model.world.weather.symbol
                            : (sky == .day ? "sun.max.fill" : (sky == .night ? "moon.stars.fill" : "sunset.fill")))
                    Text(model.cityTime).monospacedDigit()
                    Text("·")
                    Text(model.world.season.rawValue + " · " + model.world.weather.rawValue)
                    Text("·")
                    Text(model.activityLabel).lineLimit(1)
                }.font(.system(size: 12, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(sky == .night ? Color.white : ConsoleInk.navy)
            .padding(.leading, 20).offset(y: -11)
        }
        .frame(height: 112)
        .overlay(alignment: .topTrailing) {
            Button {
                model.quit()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "power")
                    Text("退出")
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 74, height: 32)
            }
            .buttonStyle(KeycapStyle(fill: Color(hex: 0xbf383c), edge: Color(hex: 0x822938)))
            .keyboardShortcut("q", modifiers: .command)
            .accessibilityLabel("退出桌面背后的世界")
            .help("完全退出应用并停止监听（⌘Q）")
            .padding([.top, .trailing], 16)
        }
    }
    private var dashboard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                HStack(spacing: 1) {
                    mode(false, "实况", "waveform")
                    mode(true, "演示", "play.fill")
                }
                .padding(3).background(ConsoleInk.light, in: RoundedRectangle(cornerRadius: 10))
                Spacer(minLength: 0)
                Button {
                    model.toggleVisibility()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: model.visible ? "eye.slash" : "eye")
                        Text(model.visible ? "隐藏" : "显示")
                        Text(model.shortcutLabel).font(.system(size: 12, weight: .semibold)).foregroundStyle(ConsoleInk.muted)
                    }.frame(width: 132, height: 34)
                }.buttonStyle(KeycapStyle(fill: ConsoleInk.paper))
                    .help("切换桌面世界的显示与隐藏")
            }.frame(height: 41)
            HStack(spacing: 5) {
                Text("调度台").font(.system(size: 15, weight: .bold))
                Spacer()
                if model.firstTour {
                    Text("巡游结束后自动回到实况")
                        .foregroundStyle(ConsoleInk.muted).font(.system(size: 11))
                } else {
                    Text(model.demo ? "正在循环演示" : "点按模拟一次")
                        .foregroundStyle(ConsoleInk.muted).font(.system(size: 12))
                }
            }.padding(.top, 16).padding(.bottom, 10)
            let grid = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)
            LazyVGrid(columns: grid, spacing: 9) {
                ForEach(EventKind.allCases, id: \.self) { kind in
                    Button {
                        model.send(kind)
                    } label: {
                        HStack(spacing: 4) {
                            pixelImage(Illustrations.actions[kind]!, 32, 30)
                            Text(actionNames[kind] ?? kind.rawValue).font(.system(size: 13, weight: .semibold))
                        }.frame(maxWidth: .infinity).frame(height: 45)
                    }
                    .buttonStyle(KeycapStyle(fill: Color(hex: 0xfff8e6), edge: Color(hex: 0xe3d4b5)))
                    .accessibilityLabel(kind.rawValue)
                    .help(kind.explanation)
                }
            }
            HStack {
                Text("城里刚刚发生").font(.system(size: 15, weight: .bold))
                Spacer()
                Button {
                    model.navigate(.journal)
                } label: {
                    HStack(spacing: 3) {
                        Text("全部动态")
                        Image(systemName: "chevron.right").font(.caption2.bold())
                    }.foregroundStyle(ConsoleInk.jade).font(.system(size: 12, weight: .semibold))
                }
            }.padding(.top, 22).padding(.bottom, 4)
            ForEach(Array(model.world.journal.prefix(2))) { entry in
                JournalRow(model: model, item: entry, compact: true)
            }
            Spacer(minLength: 0)
            if !model.demo && model.preferences.folders.isEmpty {
                Button {
                    model.navigate(.sources)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "folder.badge.plus")
                        Text("选择文件夹，联动下载和回收")
                        Image(systemName: "chevron.right").font(.caption2)
                    }.font(.system(size: 12, weight: .medium)).foregroundStyle(ConsoleInk.jade).frame(height: 20)
                }
            } else {
                HStack(spacing: 6) {
                    Image(systemName: model.preferences.clickThrough ? "cursorarrow.rays" : "hand.point.up.left")
                    Text(model.preferences.clickThrough ? "鼠标穿透" : "可拖动城市，点小人看档案")
                    Spacer()
                    if model.demo {
                        ProgressView(value: model.world.demoTime / Town.tourDuration)
                            .progressViewStyle(.linear).frame(width: 116).tint(ConsoleInk.jade)
                    } else {
                        Text("已观察 \(model.preferences.folders.count) 个文件夹")
                    }
                }.frame(height: 20).foregroundStyle(ConsoleInk.muted).font(.system(size: 12))
            }
        }.padding(.horizontal, 18).padding(.vertical, 15)
    }
    private let actionNames: [EventKind: String] = [
        .copy: "搬副本", .trash: "收垃圾", .download: "送货", .launch: "盖楼", .cpu: "堵车", .idle: "摸鱼",
    ]
    private func mode(_ demo: Bool, _ title: String, _ symbol: String) -> some View {
        let selected = model.demo == demo
        return Button {
            model.setDemo(demo)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: symbol).font(.system(size: 11, weight: .bold))
                Text(title)
            }
            .font(.system(size: 13, weight: .bold))
            .frame(width: 86, height: 32)
            .foregroundStyle(selected ? Color.white : ConsoleInk.navy)
            .background(selected ? ConsoleInk.navy : .clear, in: RoundedRectangle(cornerRadius: 8))
            .contentShape(Rectangle())
        }
        .help(demo ? "循环演示十种联动与城市成长" : "跟随系统事件与本机时间")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
    private var tabs: some View {
        HStack(spacing: 0) {
            tab(.city, "城市", "building.2.fill")
            tab(.residents, "居民", "person.2.fill")
            tab(.world, "世界", "globe.asia.australia.fill")
            tab(.settings, "设置", "gearshape.fill")
        }
        .frame(width: 384, height: 56)
        .background(ConsoleInk.light)
        .overlay(alignment: .top) { Rectangle().fill(ConsoleInk.edge).frame(height: 1) }
    }
    private func tab(_ page: Page, _ label: String, _ icon: String) -> some View {
        let selected =
            model.page == page || (page == .world && model.page == .growth)
            || (page == .residents && model.page == .home)
            || (page == .settings && model.page == .sources)
            || (page == .city && (model.page == .journal || model.page == .landmark))
        return Button {
            model.navigate(page)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 14, weight: .semibold))
                Text(label).font(.system(size: 14, weight: selected ? .bold : .medium))
            }
            .foregroundStyle(selected ? ConsoleInk.jade : ConsoleInk.muted)
            .frame(maxWidth: .infinity).frame(height: 56)
            .overlay(alignment: .top) { if selected { Rectangle().fill(ConsoleInk.jade).frame(width: 65, height: 3) } }
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
