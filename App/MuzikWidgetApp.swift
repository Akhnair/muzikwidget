import SwiftUI

@main
struct MuzikWidgetApp: App {
    private let bridge = MusicBridge()

    init() {
        bridge.start()
    }

    var body: some Scene {
        MenuBarExtra("Müzik Widget", systemImage: "music.note") {
            Text("Müzik widget arka planda çalışıyor")
            Divider()
            Button("Şimdi güncelle") { bridge.poll(force: true) }
            Button("Çıkış") { NSApplication.shared.terminate(nil) }
        }
    }
}
