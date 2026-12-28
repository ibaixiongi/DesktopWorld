import Foundation

public enum Landmark: String, CaseIterable, Sendable {
    case terminal, depot, printer, furnace, studio, cafe, fountain
    public var name: String {
        switch self {
        case .terminal: return "微笑总机"
        case .depot: return "云朵仓库"
        case .printer: return "双份复印社"
        case .furnace: return "回收工厂"
        case .studio: return "应用工地"
        case .cafe: return "半糖咖啡屋"
        case .fountain: return "存档广场"
        }
    }
    public var description: String {
        switch self {
        case .terminal: return "全城的调度员。忙起来会冒汗，入夜后常常偷偷闭眼。"
        case .depot: return "下载完成后，货车把包裹送到这里。屋顶的天线正在接收云端信号。"
        case .printer: return "一份文件进门，两份文件出门。纸箱的折痕都是手工压的。"
        case .furnace: return "删除的文件在这里拆开，变成下一栋房子的原料。"
        case .studio: return "每次打开应用，施工队都会挂起一块新招牌。"
        case .cafe: return "有咖啡、热牛奶和全城最快的小道消息。"
        case .fountain: return "小人们喜欢在这儿碰头。传说对着金色文件夹许愿就不会丢稿。"
        }
    }
    /// The front corner of the foundation.
    public var base: Point {
        switch self {
        case .terminal: return Point(299, 135)
        case .depot: return Point(191, 173)
        case .printer: return Point(94, 217)
        case .furnace: return Point(475, 220)
        case .studio: return Point(381, 171)
        case .cafe: return Point(385, 266)
        case .fountain: return Point(288, 218)
        }
    }
}

public enum AppBadge: String, CaseIterable, Sendable {
    case compass, note, camera, code, terminal, mail, chat, music, pencil, calculator, calendar, star
    public static func recognize(_ title: String, _ bundleID: String = "") -> AppBadge {
        let text = (title + " " + bundleID).lowercased()
        let classes: [(AppBadge, [String])] = [
            (.compass, ["safari", "chrome", "firefox", "edge", "browser", "浏览器", "arc.app"]),
            (.code, ["xcode", "vscode", "codex", "cursor", "studio", "jetbrains", "sublime"]),
            (.terminal, ["terminal", "iterm", "warp", "终端", "ghostty"]),
            (.mail, ["mail", "outlook", "邮件"]),
            (.chat, ["chat", "weixin", "wechat", "微信", "messages", "feishu", "信息", "qq", "slack", "telegram"]),
            (.music, ["music", "音乐", "spotify", "podcast", "garageband", "播客"]),
            (.pencil, ["paint", "illustrator", "figma", "sketch", "photoshop", "画图", "设计"]),
            (.camera, ["photo", "quicktime", "preview", "图片", "照片", "预览", "camera", "video"]),
            (.note, ["note", "text", "备忘", "文稿", "word", "文档", "pages", "obsidian", "typora"]),
            (.calculator, ["calc", "numbers", "计算器", "excel"]),
            (.calendar, ["calendar", "日历", "reminder", "提醒事项"]),
        ]
        return classes.first { $0.1.contains(where: { text.contains($0) }) }?.0 ?? .star
    }
    public var sample: String {
        switch self {
        case .compass: return "浏览器"
        case .code: return "代码编辑器"
        case .camera: return "相册"
        case .terminal: return "终端"
        case .note: return "备忘录"
        case .mail: return "邮件"
        case .chat: return "信息"
        case .music: return "音乐"
        case .pencil: return "绘图板"
        case .calculator: return "计算器"
        case .calendar: return "日历"
        case .star: return "星星工作室"
        }
    }
}
