import Foundation

/// Writes a small local snapshot, and retains a previous valid generation.
/// An unreadable or newer save is never overwritten with a default game.
public final class CityStore {
    public enum SaveError: Error { case incompatible, unavailable }
    let directory: URL
    let primary: URL
    let previous: URL
    public init(directory: URL) {
        self.directory = directory
        primary = directory.appendingPathComponent("city.json")
        previous = directory.appendingPathComponent("city.previous.json")
    }
    public static var local: CityStore {
        let root =
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return CityStore(directory: root.appendingPathComponent("local.desktopworld.pixelcity", isDirectory: true))
    }
    private func decode(_ data: Data) throws -> CityArchive {
        struct Version: Decodable { let schema: Int }
        guard try JSONDecoder().decode(Version.self, from: data).schema == 1 else { throw SaveError.incompatible }
        let archive = try JSONDecoder().decode(CityArchive.self, from: data)
        guard Set(archive.people.map(\.id)) == Set(Profile.all.map(\.id)),
            archive.people.count == Profile.all.count
        else { throw SaveError.unavailable }
        return archive
    }
    public func read() throws -> CityArchive? {
        var exists = false
        for file in [primary, previous] where FileManager.default.fileExists(atPath: file.path) {
            exists = true
            do { return try decode(Data(contentsOf: file)) } catch SaveError.incompatible { throw SaveError.incompatible } catch
            { continue }
        }
        if exists { throw SaveError.unavailable }
        return nil
    }
    public func write(_ snapshot: CityArchive) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(snapshot)
        _ = try decode(data)
        if FileManager.default.fileExists(atPath: primary.path) {
            let prior = try Data(contentsOf: primary)
            do {
                _ = try decode(prior)
                try prior.write(to: previous, options: .atomic)
            } catch SaveError.incompatible { throw SaveError.incompatible } catch {
                guard let fallback = try? Data(contentsOf: previous), (try? decode(fallback)) != nil else {
                    throw SaveError.unavailable
                }
            }
        }
        try data.write(to: primary, options: .atomic)
    }
}
