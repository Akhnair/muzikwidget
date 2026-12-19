import Foundation
import AppKit
import WidgetKit

private let darwinCallback: CFNotificationCallback = { _, observer, _, _, _ in
    guard let observer else { return }
    let bridge = Unmanaged<MusicBridge>.fromOpaque(observer).takeUnretainedValue()
    DispatchQueue.main.async { bridge.handleCommand() }
}

final class MusicBridge {
    private var timer: Timer?
    private var last = NowPlaying.empty
    private var lastTrackKey = ""

    func start() {
        // Widget'tan gelen düğme komutları
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            Unmanaged.passUnretained(self).toOpaque(),
            darwinCallback,
            Shared.darwinNote as CFString,
            nil, .deliverImmediately)

        // Müzik şarkı/durum değiştirince anında haber verir
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.Music.playerInfo"),
            object: nil, queue: .main) { [weak self] _ in self?.poll() }

        poll(force: true)
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            self?.poll()
        }
    }

    private var musicRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Music").isEmpty
    }

    @discardableResult
    private func run(_ source: String) -> NSAppleEventDescriptor? {
        var err: NSDictionary?
        let result = NSAppleScript(source: source)?.executeAndReturnError(&err)
        if let err { NSLog("AppleScript hata: \(err)") }
        return result
    }

    func poll(force: Bool = false) {
        guard musicRunning else {
            update(.empty, force: force)
            return
        }

        let info = run("""
        tell application "Music"
            if player state is stopped then return "stopped"
            set d to (ASCII character 31)
            set t to current track
            return (player state as text) & d & (name of t) & d & (artist of t) & d & (album of t)
        end tell
        """)?.stringValue ?? "stopped"

        let parts = info.components(separatedBy: "\u{1F}")
        var now = NowPlaying(isRunning: true, isPlaying: false, title: "", artist: "", album: "", hasArtwork: false)
        if parts.count >= 4 {
            now.isPlaying = parts[0] == "playing"
            now.title = parts[1]
            now.artist = parts[2]
            now.album = parts[3]

            let key = "\(parts[1])|\(parts[2])|\(parts[3])"
            if key != lastTrackKey {
                lastTrackKey = key
                saveArtwork()
            }
            now.hasArtwork = (Shared.artworkURL.map { FileManager.default.fileExists(atPath: $0.path) } ?? false)
        } else {
            lastTrackKey = ""
            if let url = Shared.artworkURL { try? FileManager.default.removeItem(at: url) }
        }
        update(now, force: force)
    }

    private func update(_ now: NowPlaying, force: Bool) {
        guard force || now != last else { return }
        last = now
        now.save()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func saveArtwork() {
        guard let url = Shared.artworkURL else { return }
        try? FileManager.default.removeItem(at: url)
        let desc = run("""
        tell application "Music"
            try
                return data of artwork 1 of current track
            on error
                return missing value
            end try
        end tell
        """)
        let data = desc?.data ?? Data()
        guard data.count > 200, let jpeg = Self.thumbnail(from: data) else { return }
        try? jpeg.write(to: url, options: .atomic)
    }

    /// Widget görsel sınırı için kapağı 300x300'e küçültür.
    private static func thumbnail(from data: Data, side: Int = 300) -> Data? {
        guard let img = NSImage(data: data),
              let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        img.draw(in: NSRect(x: 0, y: 0, width: side, height: side),
                 from: .zero, operation: .copy, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .jpeg, properties: [.compressionFactor: 0.85])
    }

    func handleCommand() {
        guard let url = Shared.commandURL,
              let text = try? String(contentsOf: url, encoding: .utf8),
              let cmd = MusicCommand(rawValue: text.trimmingCharacters(in: .whitespacesAndNewlines))
        else { return }
        try? FileManager.default.removeItem(at: url)

        switch cmd {
        case .playPause: run("tell application \"Music\" to playpause")
        case .next:      run("tell application \"Music\" to next track")
        case .previous:  run("tell application \"Music\" to previous track")
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            self?.poll(force: true)
        }
    }
}
