import CoreGraphics
import WorldCore

public enum CityArt {
    public static func preview(scale: Int, seconds: Double, sky: SkyChoice = .day, transparent: Bool = false) -> CGImage {
        let town = Town()
        town.setDemo(true)
        town.sky = sky
        town.advance(seconds)
        let bg: Ink = sky == .night ? 0x1c213b : (sky == .sunset ? 0xf9b48f : 0x93cfea)
        return Catalog().image(Composition(town).layers, scale: scale, backdrop: transparent ? nil : bg)
    }
}
