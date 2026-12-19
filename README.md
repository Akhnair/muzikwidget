<p align="center"><img src="docs/icon.png" width="128" alt="Müzik Widget ikonu"></p>

# Müzik Widget (Mac)

Apple Music'te (Müzik uygulaması) çalan şarkıyı masaüstü widget'ında gösterir: şarkı adı, sanatçı, albüm, kapak ve oynat/duraklat, ileri, geri düğmeleri.

<p align="center"><img src="docs/widget.png" width="420" alt="Widget örneği (örnek verilerle)"></p>

## Kurulum
1. `brew install xcodegen`
2. Bu klasörde: `xcodegen`
3. `MuzikWidget.xcodeproj` dosyasını Xcode'da aç.
4. `project.yml` içindeki `DEVELOPMENT_TEAM` ve App Group kimliğini (`<TEAM_ID>.com.akhnair.muzikwidget`, `Shared/Shared.swift` ve entitlements dosyalarında da) kendi Apple Team ID'nle değiştir.
5. Her iki hedefte (MuzikWidget, MuzikWidgetExtension) Signing & Capabilities → Team seç.
6. Şemayı MuzikWidget seçip Run (⌘R). Menü çubuğunda ♪ simgesi çıkar. İlk açılışta Müzik'i denetleme iznini ver.
7. Masaüstüne sağ tık → Widget'ları Düzenle → "Müzik Widget".

Gereksinim: macOS 14+.

## Lisans
MIT, bkz. [LICENSE](LICENSE).
