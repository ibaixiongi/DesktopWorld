import SwiftUI
import WorldArt
import WorldCore

struct ResidentsView: View {
    @ObservedObject var model: Controller
    var body: some View {
        let r = model.world.residents[model.selected]
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(Color(hex: 0xbfe8da))
                    pixelImage(CityArt.portraitInAction(r), 88, 88)
                }.frame(width: 88, height: 88).clipShape(RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(r.profile.name).font(.system(size: 19, weight: .bold))
                        Text(r.profile.role).font(.system(size: 12, weight: .semibold)).foregroundStyle(ConsoleInk.jade)
                        Spacer()
                        Text(r.mood.rawValue).font(.system(size: 12, weight: .semibold)).foregroundStyle(ConsoleInk.red)
                    }
                    Text("\(r.profile.trait.rawValue) · 正在\(r.activity)").lineLimit(1)
                    Text("“\(r.thought)”")
                        .font(.system(size: 12, weight: .regular)).foregroundStyle(ConsoleInk.muted)
                        .lineLimit(2).frame(height: 32, alignment: .topLeading).multilineTextAlignment(.leading)
                }
            }
            HStack(spacing: 12) {
                HStack(spacing: 5) {
                    Image(systemName: "bolt.fill").foregroundStyle(ConsoleInk.jade)
                    Text("体力")
                    ProgressView(value: r.energy).frame(width: 77).progressViewStyle(.linear)
                }
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "shippingbox")
                    Text("完成 \(r.completed) 单")
                }
                if let friend = r.bonds.sorted(by: { a, b in a.value != b.value ? a.value > b.value : a.key < b.key }).first {
                    HStack(spacing: 3) {
                        Image(systemName: "heart.fill").foregroundStyle(Color(hex: 0xdd5970))
                        Text(Profile.all[friend.key].name)
                    }
                }
            }.font(.system(size: 12, weight: .medium)).foregroundStyle(ConsoleInk.muted)
            Divider()
            HStack {
                Text("居民名册").font(.system(size: 15, weight: .bold))
                Spacer()
                Button {
                    model.navigate(.home)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "house.fill")
                        Text(r.profile.name + "的小屋")
                        Image(systemName: "chevron.right").font(.caption2.bold())
                    }.foregroundStyle(ConsoleInk.jade).font(.system(size: 12, weight: .semibold))
                        .frame(minWidth: 110, minHeight: 26, alignment: .trailing).contentShape(Rectangle())
                }.help("查看小屋、收藏和生活日记")
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 6), spacing: 6) {
                ForEach(Profile.all) { p in
                    let active = p.id == r.id
                    Button {
                        model.selectResident(p.id)
                    } label: {
                        VStack(spacing: 0) {
                            pixelImage(Illustrations.avatars[p.id], 42, 40)
                            Text(p.name).font(.system(size: 12, weight: active ? .bold : .medium))
                        }
                        .frame(maxWidth: .infinity).frame(height: 62)
                        .background(active ? ConsoleInk.amber : Color.clear, in: RoundedRectangle(cornerRadius: 9))
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel(p.name + "，" + p.role)
                    .accessibilityAddTraits(active ? .isSelected : [])
                    .help(p.role + " · " + p.trait.rawValue)
                }
            }
            HStack(spacing: 10) {
                Button {
                    model.visit(.greet)
                } label: {
                    Label("打个招呼", systemImage: "hand.wave.fill").frame(maxWidth: .infinity).frame(height: 29)
                }.buttonStyle(KeycapStyle(fill: ConsoleInk.sea, edge: Color(hex: 0x80b8aa)))
                let seconds = Int(ceil(r.coffeeWait))
                Button {
                    model.visit(.coffee)
                } label: {
                    Label(seconds > 0 ? "慢慢喝 · \(seconds)s" : "送杯咖啡", systemImage: "cup.and.saucer.fill")
                        .frame(maxWidth: .infinity).frame(height: 29)
                }.buttonStyle(KeycapStyle(fill: Color(hex: 0xffedc3), edge: Color(hex: 0xe5bf7a)))
                    .disabled(seconds > 0).opacity(seconds > 0 ? 0.65 : 1)
                    .help("给\(r.profile.name)补充一点体力和好心情")
            }.font(.system(size: 12, weight: .semibold))
        }.padding(.horizontal, 18).padding(.vertical, 14)
    }
}

struct JournalRow: View {
    @ObservedObject var model: Controller
    let item: JournalEntry
    var compact = false
    var body: some View {
        Button {
            if let id = item.residentID { model.openResident(id) } else if compact { model.navigate(.journal) }
        } label: {
            HStack(spacing: 8) {
                if let id = item.residentID {
                    pixelImage(Illustrations.avatars[id], 32, 30)
                } else if let event = item.event {
                    pixelImage(Illustrations.actions[event]!, 28, 26).frame(width: 32)
                } else {
                    pixelImage(Illustrations.app, 30, 30).frame(width: 32)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.message).lineLimit(1).truncationMode(.tail)
                    if !compact {
                        let age = Int(max(0, model.world.elapsed - item.time))
                        Text(age < 60 ? "\(age) 秒前" : "\(age/60) 分钟前").foregroundStyle(ConsoleInk.muted)
                            .font(.system(size: 11, weight: .medium))
                    }
                }
                Spacer(minLength: 2)
                Text(item.origin.rawValue).font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(item.origin == .system ? ConsoleInk.jade : ConsoleInk.muted)
            }
            .frame(height: compact ? 34 : 46)
            .contentShape(Rectangle())
        }.disabled(!compact && item.residentID == nil)
    }
}

struct HistoryView: View {
    @ObservedObject var model: Controller
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            NavHeading(model: model, title: "城市动态", back: .city)
            HStack(spacing: 12) {
                ForEach([EventKind.copy, .trash, .download, .launch], id: \.self) { event in
                    HStack(spacing: 3) {
                        pixelImage(Illustrations.actions[event]!, 24, 23)
                        Text("\(model.world.totals[event] ?? 0)").monospacedDigit().fontWeight(.semibold)
                    }.frame(maxWidth: .infinity)
                }
            }.padding(.vertical, 4).background(ConsoleInk.light, in: RoundedRectangle(cornerRadius: 9))
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(model.world.journal) { entry in
                        JournalRow(model: model, item: entry)
                        Divider()
                    }
                }.padding(.trailing, 6)
            }
            Text("保留本次运行的最近 60 条动态，不记录文件名。")
                .font(.system(size: 11)).foregroundStyle(ConsoleInk.muted)
        }.padding(17)
    }
}

struct NavHeading: View {
    @ObservedObject var model: Controller
    let title: String
    let back: Page
    var body: some View {
        HStack {
            Button {
                model.navigate(back)
            } label: {
                Image(systemName: "chevron.left").font(.system(size: 13, weight: .bold)).frame(width: 22, height: 25)
            }.accessibilityLabel("返回")
            Text(title).font(.system(size: 16, weight: .bold))
            Spacer()
        }
    }
}

struct LandmarkView: View {
    @ObservedObject var model: Controller
    private var event: EventKind {
        switch model.place {
        case .terminal: return .cpu
        case .depot: return .download
        case .printer: return .copy
        case .furnace: return .trash
        case .studio: return .launch
        case .cafe, .fountain: return .idle
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            NavHeading(model: model, title: model.place.name, back: .city)
            HStack(spacing: 14) {
                Image(decorative: CityArt.structure(model.place), scale: 1)
                    .interpolation(.none).resizable().scaledToFit().frame(width: 96, height: 88)
                VStack(alignment: .leading, spacing: 4) {
                    if model.place == .studio {
                        Text("当前应用 · \(model.world.studioName)").fontWeight(.bold).lineLimit(1)
                    }
                    Text(model.place.description).lineSpacing(4)
                }
            }.frame(height: 92)
            Divider()
            Text(event.explanation).foregroundStyle(ConsoleInk.muted)
            Button {
                model.send(event)
            } label: {
                Label("演示 · " + event.rawValue, systemImage: "play.fill")
                    .padding(.horizontal, 16).frame(height: 37)
            }.buttonStyle(KeycapStyle(fill: ConsoleInk.amber, edge: Color(hex: 0xc48645)))
            if let latest = model.world.journal.first(where: { $0.event == event }) {
                JournalRow(model: model, item: latest)
            }
            Spacer(minLength: 0)
            Text("拖动岛屿可以移动它，右键打开调度台。").font(.system(size: 12)).foregroundStyle(ConsoleInk.muted)
        }.padding(18)
    }
}
