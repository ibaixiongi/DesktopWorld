import Foundation
import WorldArt
import WorldCore

let args = CommandLine.arguments
let output = URL(fileURLWithPath: args.dropFirst().first ?? "Previews/City.png")
do {
    if args.contains("movie") {
        try Movie.create(at: output)
    } else if args.contains("icon") {
        try CityArt.icon().writePNG(output)
    } else {
        let time = args.count > 2 ? (Double(args[2]) ?? 4) : 4
        let sky: SkyChoice = args.contains("night") ? .night : (args.contains("dusk") ? .sunset : .day)
        if args.contains("room") {
            let town = Town()
            let id = max(0, min(11, Int(time)))
            let r = town.residents[id]
            if args.contains("home") {
                town.sendHome(id)
                town.advance(20)
            }
            try CityArt.room(r, hour: sky == .night ? 23 : 12).writePNG(output)
        } else if args.contains("sky") {
            let town = Town()
            town.setDemo(true)
            town.sky = sky
            town.advance(time)
            if args.contains("full") { town.preview(.airship) }
            if args.contains("snow") { town.weatherChoice = .snow }
            if args.contains("rain") { town.weatherChoice = .rain }
            if args.contains("sunny") { town.weatherChoice = .clear }
            try Showcase().frame(town).writePNG(output)
        } else {
            try CityArt.preview(scale: 2, seconds: time, sky: sky, transparent: args.contains("clear")).writePNG(output)
        }
    }
    print(output.path)
} catch {
    fputs("无法导出 \(output.lastPathComponent)。\(error.localizedDescription)\n", stderr)
    exit(EXIT_FAILURE)
}
