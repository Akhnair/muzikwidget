import WidgetKit
import SwiftUI
import ImageIO
import AppIntents

struct MuzikEntry: TimelineEntry {
    let date: Date
    let state: NowPlaying
    let art: CGImage?
}

struct MuzikProvider: TimelineProvider {
    private func current() -> MuzikEntry {
        let state = NowPlaying.load()
        var art: CGImage?
        if state.hasArtwork, let url = Shared.artworkURL,
           let src = CGImageSourceCreateWithURL(url as CFURL, nil) {
            // Tam çözülmüş bitmap: WidgetKit tembel NSImage'i boş çizebiliyor
            art = CGImageSourceCreateImageAtIndex(src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
        }
        return MuzikEntry(date: .now, state: state, art: art)
    }

    func placeholder(in context: Context) -> MuzikEntry {
        MuzikEntry(date: .now,
                   state: NowPlaying(isRunning: true, isPlaying: true, title: "Şarkı Adı", artist: "Sanatçı", album: "Albüm", hasArtwork: false),
                   art: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (MuzikEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : current())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MuzikEntry>) -> Void) {
        completion(Timeline(entries: [current()], policy: .after(.now.addingTimeInterval(300))))
    }
}

struct MuzikWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: MuzikEntry

    var body: some View {
        Group {
            if !entry.state.isRunning || entry.state.title.isEmpty {
                idle
            } else if family == .systemSmall {
                small
            } else {
                medium
            }
        }
        .containerBackground(for: .widget) { background }
    }

    // MARK: Arka plan: kapak bulanık + koyu perde
    private var background: some View {
        ZStack {
            Color.black
            if let art = entry.art {
                Image(decorative: art, scale: 1)
                    .resizable().scaledToFill()
                    .blur(radius: 30)
                    .opacity(0.8)
            } else {
                LinearGradient(colors: [.pink, .red.opacity(0.7), .black],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .opacity(0.6)
            }
            Color.black.opacity(0.25)
        }
    }

    private var cover: some View {
        Group {
            if let art = entry.art {
                Image(decorative: art, scale: 1).resizable().scaledToFill()
            } else {
                ZStack {
                    Color.white.opacity(0.12)
                    Image(systemName: "music.note")
                        .font(.largeTitle).foregroundStyle(.white.opacity(0.7))
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .shadow(radius: 6, y: 3)
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.state.title).font(.headline).lineLimit(1)
            Text(entry.state.artist).font(.subheadline).foregroundStyle(.white.opacity(0.8)).lineLimit(1)
        }
        .foregroundStyle(.white)
    }

    private var controls: some View {
        HStack(spacing: 18) {
            Button(intent: PreviousTrackIntent()) { Image(systemName: "backward.fill") }
            Button(intent: PlayPauseIntent()) {
                Image(systemName: entry.state.isPlaying ? "pause.fill" : "play.fill").font(.title2)
            }
            Button(intent: NextTrackIntent()) { Image(systemName: "forward.fill") }
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                cover.frame(width: 56)
                Spacer()
            }
            Spacer(minLength: 0)
            titles
            controls
        }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            cover
            VStack(alignment: .leading, spacing: 8) {
                Spacer(minLength: 0)
                titles
                if !entry.state.album.isEmpty {
                    Text(entry.state.album).font(.caption).foregroundStyle(.white.opacity(0.6)).lineLimit(1)
                }
                controls
                Spacer(minLength: 0)
            }
            Spacer(minLength: 0)
        }
    }

    private var idle: some View {
        Link(destination: URL(string: "music://")!) {
            VStack(spacing: 8) {
                Image(systemName: "music.note").font(.largeTitle)
                Text(entry.state.isRunning ? "Çalan şarkı yok" : "Müzik kapalı").font(.headline)
                Text("Açmak için dokun").font(.caption).opacity(0.7)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct MuzikWidget: Widget {
    let kind = "MuzikWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MuzikProvider()) { entry in
            MuzikWidgetView(entry: entry)
        }
        .configurationDisplayName("Müzik")
        .description("Apple Music'te çalan şarkıyı gösterir ve kontrol eder.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct MuzikWidgetBundle: WidgetBundle {
    var body: some Widget { MuzikWidget() }
}
