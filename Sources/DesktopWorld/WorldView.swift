import SwiftUI
import WorldArt
import WorldCore

private func art(_ cg: CGImage, _ size: CGFloat) -> some View {
    Image(decorative: cg, scale: 1).interpolation(.none).resizable().scaledToFit().frame(width: size, height: size)
}

struct WorldView: View {
    @ObservedObject var model: Controller
    private var town: Town { model.world }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            progress
            HStack {
                Text("四季与天气").font(.system(size: 15, weight: .bold))
                Spacer()
                Text("本地模拟 · 无需定位").font(.system(size: 11)).foregroundStyle(ConsoleInk.muted)
            }.padding(.top, 14).padding(.bottom, 6)
            HStack(spacing: 10) {
                Label("季节", systemImage: "leaf").frame(width: 65, alignment: .leading)
                Picker("季节", selection: model.binding(\.season)) {
                    ForEach(Season.allCases, id: \.self) { s in Text(s.rawValue).tag(s) }
                }.pickerStyle(.segmented).labelsHidden()
            }.frame(height: 27)
            HStack(spacing: 10) {
                Label("天气", systemImage: town.weather.symbol).frame(width: 65, alignment: .leading)
                Picker("天气", selection: model.binding(\.weather)) {
                    ForEach(Weather.allCases, id: \.self) { w in Text(w.rawValue).tag(w) }
                }.pickerStyle(.segmented).labelsHidden()
            }.frame(height: 27)
            HStack {
                Text("系统联动").font(.system(size: 15, weight: .bold))
                Spacer()
                Text("点按模拟 16 秒 · 再点结束").font(.system(size: 11)).foregroundStyle(ConsoleInk.muted)
            }.padding(.top, 14).padding(.bottom, 8)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 9) {
                ForEach(CitySignal.allCases) { signal in tile(signal) }
            }
            Spacer(minLength: 0)
        }.padding(.horizontal, 18).padding(.vertical, 14)
    }
    private var progress: some View {
        let stage = town.district
        let next = stage.next
        let preview = town.previewDistrict
        let current = District.duration(town.activeSeconds)
        let subtitle =
            next.map { current + "  ·  再用 " + District.duration(ceil($0.seconds - town.activeSeconds)) + " 开放" + $0.title }
            ?? "累计 " + current + "  ·  六座地标全部开放"
        return Button {
            model.navigate(.growth)
        } label: {
            HStack(spacing: 11) {
                art(Illustrations.districts[preview ?? stage]!, 50)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text("城市成长").font(.system(size: 15, weight: .bold))
                        Text("Lv.\(stage.rawValue) · " + stage.title).font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ConsoleInk.jade)
                    }
                    Text(preview.map { "正在预览 · " + $0.title } ?? subtitle).font(.system(size: 11, weight: .medium))
                        .foregroundStyle(ConsoleInk.muted).lineLimit(1).minimumScaleFactor(0.8)
                    ProgressView(value: town.constructionProgress).progressViewStyle(.linear)
                }
                Image(systemName: "chevron.right").font(.caption.bold())
            }.padding(.horizontal, 12).frame(height: 73).contentShape(Rectangle())
        }.buttonStyle(KeycapStyle(fill: Color(hex: 0xe4f3e2), edge: Color(hex: 0xabcab9)))
            .help("查看所有地标和开放条件")
    }
    private func caption(_ s: CitySignal) -> String {
        if town.previewing(s) { return "模拟中 · 点按结束" }
        if model.demo { return town.activeSignals.contains(s) ? "巡游演示中" : "演示待命" }
        if !model.visible { return "实况已暂停" }
        if s == .music && !model.preferences.music { return "监听已关闭" }
        return town.conditions.caption(s)
    }
    private func tile(_ s: CitySignal) -> some View {
        let active = town.activeSignals.contains(s)
        return Button {
            model.preview(s)
        } label: {
            HStack(spacing: 9) {
                art(Illustrations.signals[s]!, 35)
                VStack(alignment: .leading, spacing: 3) {
                    Text(s.title).font(.system(size: 13, weight: .semibold))
                    Text(caption(s)).font(.system(size: 11)).foregroundStyle(active ? ConsoleInk.jade : ConsoleInk.muted)
                        .lineLimit(1).minimumScaleFactor(0.87)
                }
                Spacer(minLength: 0)
                Circle().fill(active ? ConsoleInk.jade : Color(hex: 0xd5ccb7)).frame(width: 6, height: 6)
            }.padding(.horizontal, 9).frame(maxWidth: .infinity).frame(height: 51).contentShape(Rectangle())
        }.buttonStyle(
            KeycapStyle(
                fill: active ? ConsoleInk.sea : Color(hex: 0xfff7e3), edge: active ? Color(hex: 0x80b8aa) : Color(hex: 0xe3d4b5)
            )
        )
        .help(s.reaction).accessibilityLabel(s.title + "，" + caption(s))
    }
}

struct GrowthView: View {
    @ObservedObject var model: Controller
    var body: some View {
        let current = model.world.district
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 0) {
                NavHeading(model: model, title: "城市成长", back: .world)
                Text("已累计 " + District.duration(model.world.activeSeconds))
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(ConsoleInk.jade)
            }
            Text("显示城市并在实况下使用电脑时计时。点按可预览 18 秒。")
                .font(.system(size: 11)).foregroundStyle(ConsoleInk.muted).lineLimit(1).minimumScaleFactor(0.87)
            ForEach(District.allCases) { stage in
                row(stage, unlocked: stage.rawValue <= current.rawValue)
            }
        }.padding(.horizontal, 18).padding(.vertical, 12)
    }
    private func row(_ stage: District, unlocked: Bool) -> some View {
        let preview = model.world.previewDistrict == stage
        return Button {
            model.preview(stage)
        } label: {
            HStack(spacing: 9) {
                art(Illustrations.districts[stage]!, 36)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(stage.title).font(.system(size: 13, weight: .bold))
                        Text(unlocked ? "已开放" : District.duration(stage.seconds)).foregroundStyle(
                            unlocked ? ConsoleInk.jade : ConsoleInk.muted
                        )
                        .font(.system(size: 11, weight: .medium))
                    }
                    Text(stage.detail).font(.system(size: 11)).foregroundStyle(ConsoleInk.muted).lineLimit(1)
                }
                Spacer(minLength: 0)
                Text(preview ? "结束" : "预览").font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(preview ? Color.white : ConsoleInk.jade)
                    .frame(width: 45, height: 24)
                    .background(preview ? ConsoleInk.jade : Color(hex: 0xd9eddf), in: RoundedRectangle(cornerRadius: 7))
            }.padding(.horizontal, 7).frame(height: 42)
                .background(
                    preview ? Color(hex: 0xe6f5e8) : (model.world.district == stage ? ConsoleInk.light : .clear),
                    in: RoundedRectangle(cornerRadius: 9)
                )
                .contentShape(Rectangle())
        }.accessibilityLabel((preview ? "结束预览" : "预览") + stage.title)
    }
}

struct HomeView: View {
    @ObservedObject var model: Controller
    private var resident: Resident { model.world.residents[model.selected] }
    private var status: String {
        if resident.indoors { return "在家休息" }
        if resident.onWayHome { return "正在回家" }
        return resident.canGoHome ? "叫我回家" : "忙碌中"
    }
    var body: some View {
        let r = resident
        let time = Int(model.world.elapsed * 2.2) % 4
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 0) {
                NavHeading(model: model, title: r.profile.name + "的" + r.home.name, back: .residents)
                Text(r.home.address).font(.system(size: 11, weight: .medium)).foregroundStyle(ConsoleInk.muted)
            }
            HStack(spacing: 0) {
                pixelImage(CityArt.room(r, hour: model.world.hour, weather: model.world.weather, phase: time), 222, 145)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 5) {
                        Image(systemName: "hand.wave.fill").foregroundStyle(ConsoleInk.jade)
                        Text("招呼 \(r.history.greetings) 次")
                    }
                    HStack(spacing: 5) {
                        Image(systemName: "cup.and.saucer.fill").foregroundStyle(ConsoleInk.red)
                        Text("咖啡 \(r.history.coffees) 杯")
                    }
                    HStack(spacing: 5) {
                        Image(systemName: "fish.fill").foregroundStyle(Color(hex: 0x4588b2))
                        Text("收竿 \(r.catches) 次")
                    }
                    Button {
                        model.sendHome()
                    } label: {
                        Label(status, systemImage: "house.fill").frame(width: 95, height: 27)
                    }.buttonStyle(KeycapStyle(fill: ConsoleInk.sea, edge: Color(hex: 0x80b8aa)))
                        .disabled(!r.canGoHome).opacity(r.canGoHome ? 1 : 0.68)
                }.font(.system(size: 12, weight: .medium))
                Spacer(minLength: 0)
            }.frame(maxWidth: .infinity).background(Color(hex: 0xffefd2), in: RoundedRectangle(cornerRadius: 12))
            HStack(spacing: 10) {
                Text("软装配色").font(.system(size: 12, weight: .semibold))
                ForEach(0..<4, id: \.self) { color in
                    Button {
                        model.redecorate(color)
                    } label: {
                        Circle().fill(Color(hex: CityArt.furnishings[color])).frame(width: 20, height: 20)
                            .overlay {
                                if color == r.history.decor {
                                    Image(systemName: "checkmark").font(.system(size: 11, weight: .heavy)).foregroundStyle(
                                        ConsoleInk.navy)
                                }
                            }
                    }.accessibilityLabel(["珊瑚红", "蜂蜜黄", "薄荷绿", "鸢尾蓝"][color])
                        .accessibilityAddTraits(color == r.history.decor ? .isSelected : [])
                }
                Spacer()
                Text(model.saveWarning == nil ? "自动保存" : "保存异常")
                    .font(.system(size: 11)).foregroundStyle(model.saveWarning == nil ? ConsoleInk.muted : ConsoleInk.red)
                    .help(model.saveWarning ?? "每一间小屋独立保存配色")
            }.frame(height: 24)
            HStack {
                Text("生活日记").font(.system(size: 15, weight: .bold))
                Spacer()
                Text("最近 \(r.history.notes.count) 条").font(.system(size: 11)).foregroundStyle(ConsoleInk.muted)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(r.history.notes.indices, id: \.self) { i in
                        let entry = r.history.notes[i]
                        HStack(spacing: 8) {
                            Text(entry.age(on: model.world.dayIndex)).font(.system(size: 11))
                                .foregroundStyle(ConsoleInk.jade).frame(minWidth: 33, alignment: .leading)
                            Text(entry.item.caption).font(.system(size: 12))
                            Spacer(minLength: 0)
                        }.frame(minHeight: 18)
                    }
                }
            }
        }.padding(.horizontal, 18).padding(.vertical, 13)
    }
}
