import AppKit
import MacSignals
import SwiftUI
import WorldCore

struct SettingsView: View {
    @ObservedObject var model: Controller

    private func row<Content: View>(_ title: String, _ icon: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon).frame(width: 17).foregroundStyle(ConsoleInk.muted)
            Text(title)
            Spacer()
            content()
        }.frame(height: 27)
    }
    private func miniToggle(_ key: WritableKeyPath<Preferences, Bool>, _ label: String) -> some View {
        Toggle(label, isOn: model.binding(key)).toggleStyle(.switch).labelsHidden().controlSize(.small)
    }
    var body: some View {
        VStack(spacing: 0) {
            row("桌角常驻", "macwindow") {
                Picker("桌角常驻", selection: Binding(get: { model.mode }, set: { model.setMode($0) })) {
                    ForEach(DeskMode.allCases, id: \.self) { mode in Text(mode.rawValue).tag(mode) }
                }.labelsHidden().pickerStyle(.segmented).frame(width: 219)
            }.help("固定到桌角，选自由可恢复原来的大小和位置")
            row("显示位置", "macwindow.on.rectangle") {
                Menu {
                    ForEach(IslandLocation.allCases.filter { $0 != .custom }) { loc in
                        Button(loc.label) { model.binding(\.location).wrappedValue = loc }
                    }
                    if NSScreen.screens.count > 1 {
                        Divider()
                        ForEach(NSScreen.screens, id: \.self) { screen in
                            Button(screen.localizedName) { model.setScreen(DesktopLayer.screenID(screen)) }
                        }
                    }
                    Divider()
                    Button("移回主屏幕中央") { model.resetLocation() }
                } label: {
                    HStack {
                        Text(model.islandLocation.label)
                        Image(systemName: "chevron.up.chevron.down").font(.caption2)
                    }
                }.frame(width: 113)
            }
            row("城市大小", "arrow.up.left.and.down.right.magnifyingglass") {
                Picker("城市大小", selection: Binding(get: { model.islandSize }, set: { model.binding(\.size).wrappedValue = $0 }))
                {
                    ForEach(IslandSize.allCases) { s in Text(s.title).tag(s) }
                }.labelsHidden().pickerStyle(.segmented).frame(width: 219)
            }
            row("昼夜", "sun.max") {
                Picker("昼夜", selection: model.binding(\.sky)) {
                    ForEach(SkyChoice.allCases, id: \.self) { sky in Text(sky.rawValue).tag(sky) }
                }.labelsHidden().pickerStyle(.segmented).frame(width: 219)
            }
            row("悬浮在窗口上方", "square.2.layers.3d.top.filled") {
                miniToggle(\.pinned, "悬浮在窗口上方")
            }.help("关闭后，城市仅出现在桌面层")
            row("鼠标穿透", "cursorarrow.rays") {
                Text("关闭后可拖动、点选").font(.system(size: 11)).foregroundStyle(ConsoleInk.muted)
                miniToggle(\.clickThrough, "鼠标穿透")
            }
            row("悬停工具栏", "rectangle.topthird.inset.filled") {
                Text("移到小岛上短暂停留").font(.system(size: 11)).foregroundStyle(ConsoleInk.muted)
                miniToggle(\.toolbar, "悬停工具栏")
            }
            row("低功耗", "leaf") {
                Text("减少粒子和帧数").font(.system(size: 11)).foregroundStyle(ConsoleInk.muted)
                miniToggle(\.eco, "低功耗")
            }
            row("显隐快捷键", "keyboard") {
                Menu {
                    ForEach(Shortcut.allCases) { shortcut in
                        Button(shortcut.display) { model.setShortcut(shortcut) }
                    }
                } label: {
                    HStack {
                        Text(model.shortcutLabel)
                        Image(systemName: "chevron.up.chevron.down").font(.caption2)
                    }
                }.frame(width: 113)
            }
            if let warning = model.shortcutMessage {
                Text(warning).font(.system(size: 11)).foregroundStyle(ConsoleInk.red).lineLimit(1)
            }
            Divider().padding(.vertical, 6)
            Button {
                model.navigate(.sources)
            } label: {
                row("实况事件与文件夹", "folder.badge.gearshape") {
                    Text("\(model.preferences.folders.count) 个文件夹").foregroundStyle(ConsoleInk.muted)
                    Image(systemName: "chevron.right").font(.caption.bold())
                }.contentShape(Rectangle())
            }
            Spacer(minLength: 3)
            Text(model.saveWarning ?? "桌面背后的世界  2.0    ·    本地自动存档").font(.system(size: 11)).foregroundStyle(
                model.saveWarning == nil ? ConsoleInk.muted : ConsoleInk.red
            )
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .controlSize(.small).padding(.horizontal, 19).padding(.vertical, 13)
    }
}

struct SourcesView: View {
    @ObservedObject var model: Controller
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            NavHeading(model: model, title: "实况事件与文件夹", back: .settings)
            Text(model.demo || !model.visible ? "实况已暂停。显示城市并切到实况后恢复。" : "已连接应用、负载、电源、网络与空闲时间。")
                .font(.system(size: 12, weight: .medium)).foregroundStyle(ConsoleInk.jade)
            HStack {
                Text("Finder 复制文件")
                Spacer()
                Toggle("Finder 复制文件", isOn: model.binding(\.finder)).labelsHidden().toggleStyle(.switch).controlSize(.small)
            }
            Text("仅检查剪贴板是否包含文件类型，不读取内容。")
                .font(.system(size: 11)).foregroundStyle(ConsoleInk.muted)
            HStack {
                Text("音乐联动")
                Spacer()
                Toggle("音乐联动", isOn: model.binding(\.music)).labelsHidden().toggleStyle(.switch).controlSize(.small)
            }
            Text("只检测受支持的播放器是否播放，不录音或保存曲名。")
                .font(.system(size: 11)).foregroundStyle(ConsoleInk.muted)
            Divider()
            HStack(spacing: 9) {
                Button {
                    model.chooseFolder(.files)
                } label: {
                    Label("工作文件夹", systemImage: "folder.badge.plus").frame(maxWidth: .infinity).frame(height: 32)
                }.buttonStyle(KeycapStyle())
                Button {
                    model.chooseFolder(.downloads)
                } label: {
                    Label("下载文件夹", systemImage: "arrow.down.to.line").frame(maxWidth: .infinity).frame(height: 32)
                }.buttonStyle(KeycapStyle(fill: ConsoleInk.sea, edge: Color(hex: 0x80b8aa)))
            }
            if let warning = model.sourceMessage {
                Text(warning).font(.system(size: 11)).foregroundStyle(ConsoleInk.red)
            }
            if model.preferences.folders.isEmpty {
                Text("尚未选择文件夹").foregroundStyle(ConsoleInk.muted)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(model.preferences.folders) { folder in
                            HStack(spacing: 6) {
                                Image(systemName: "folder.fill").foregroundStyle(ConsoleInk.jade)
                                Text(folder.displayName).lineLimit(1).truncationMode(.middle)
                                Spacer()
                                Text(folder.purpose.rawValue).font(.system(size: 11)).foregroundStyle(ConsoleInk.muted)
                                Button {
                                    model.removeFolder(folder.id)
                                } label: {
                                    Image(systemName: "minus.circle").foregroundStyle(ConsoleInk.red).frame(
                                        width: 24, height: 24)
                                }.help("停止观察，不删除文件").accessibilityLabel("停止观察" + folder.displayName)
                            }.help(folder.path)
                        }
                    }.padding(.trailing, 5)
                }
            }
            Text("仅观察所选目录和子目录。新增或移入文件会触发搬箱或送货，删除或移出会触发回收。文件变化由系统信号推断。")
                .font(.system(size: 11)).foregroundStyle(ConsoleInk.muted).lineSpacing(2).fixedSize(
                    horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
    }
}
