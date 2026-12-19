import AppIntents

struct PlayPauseIntent: AppIntent {
    static let title: LocalizedStringResource = "Oynat / Duraklat"
    func perform() async throws -> some IntentResult {
        Shared.send(.playPause)
        return .result()
    }
}

struct NextTrackIntent: AppIntent {
    static let title: LocalizedStringResource = "Sonraki şarkı"
    func perform() async throws -> some IntentResult {
        Shared.send(.next)
        return .result()
    }
}

struct PreviousTrackIntent: AppIntent {
    static let title: LocalizedStringResource = "Önceki şarkı"
    func perform() async throws -> some IntentResult {
        Shared.send(.previous)
        return .result()
    }
}
