import Foundation
import AppKit

enum MusicCommand: String {
    case playPause, next, previous
}

enum Shared {
    static let groupID = "3GVHS8RX32.com.akhnair.muzikwidget"
    static let darwinNote = "com.akhnair.muzikwidget.command"

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
    }
    static var stateURL: URL? { containerURL?.appendingPathComponent("state.json") }
    static var artworkURL: URL? { containerURL?.appendingPathComponent("artwork.jpg") }
    static var commandURL: URL? { containerURL?.appendingPathComponent("command.txt") }

    /// Widget tarafından çağrılır: komutu dosyaya yazar, ana uygulamaya haber verir.
    static func send(_ command: MusicCommand) {
        if let url = commandURL {
            try? command.rawValue.write(to: url, atomically: true, encoding: .utf8)
        }
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(darwinNote as CFString),
            nil, nil, true)
    }
}

struct NowPlaying: Codable, Equatable {
    var isRunning: Bool
    var isPlaying: Bool
    var title: String
    var artist: String
    var album: String
    var hasArtwork: Bool

    static let empty = NowPlaying(isRunning: false, isPlaying: false, title: "", artist: "", album: "", hasArtwork: false)

    static func load() -> NowPlaying {
        guard let url = Shared.stateURL else {
            NSLog("MuzikWidget: load: stateURL yok"); return .empty
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(NowPlaying.self, from: data)
        } catch {
            NSLog("MuzikWidget: load hata: %{public}@", "\(error)")
            return .empty
        }
    }

    func save() {
        guard let url = Shared.stateURL, let data = try? JSONEncoder().encode(self) else {
            NSLog("MuzikWidget: stateURL yok (app group erişilemiyor)")
            return
        }
        do { try data.write(to: url, options: .atomic) }
        catch { NSLog("MuzikWidget: state yazılamadı: \(error)") }
    }
}
