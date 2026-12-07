# Architecture

Fluent Lyrics is a single Flutter app. One `LyricsProvider` owns playback state, fetch lifecycle, cache, and the lyrics the UI actually paints. Screens and widgets observe it via `provider`. They do not call music services themselves.

## Runtime flow

```text
platform now-playing
        |
        v
MediaService.create()  --->  LyricsProvider
        |                         |
        |                         +--> SettingsService (preferences + secure storage)
        |                         +--> LyricsService
        |                         |         |
        |                         |         +--> LyricsSourceRegistry
        |                         |         |       lrclib, musixmatch, netease,
        |                         |         |       qqmusic, kugou, youtubeMusic,
        |                         |         |       unison, cache, llm
        |                         |         +--> winner_selector
        |                         +--> LyricsCacheService (Isar)
        |                         +--> ZhConversionService (libopencc)
        v                         v
LyricsScreen / tray / LyricsStreamWriter
```

`main.dart` builds `LyricsProvider` before `runApp` so the tray can subscribe immediately. Desktop-only startup (`trayPlatformSupported`: Linux and macOS) initializes `window_manager`, `TrayService`, and `LyricsStreamWriter`. Android skips those. A global `HttpOverrides` sets the user agent to `FluentLyrics/git`.

Locale is restored from `SettingsService.getLocale()` into slang's `LocaleSettings`. `null` means follow the system. `TranslationProvider` wraps the app.

## Now playing

`MediaService.create()` picks one implementation:

| Platform | Implementation | Source |
| --- | --- | --- |
| Linux | `LinuxMediaService` | Session D-Bus, `org.mpris.MediaPlayer2.*` |
| Android | `AndroidMediaService` | `NotificationListenerService` in `MediaSessionListenerService.kt` |
| macOS | `MacOSMediaService` | `mediaremote-adapter` bundled into the app |

Linux, Android, and macOS files are `part` files of `lib/services/media_service.dart`. They share `MediaMetadata`, `MediaPlaybackStatus`, `MediaControlAbility`, and `MediaController`.

Android and macOS use the same channel names:

- `cc.koto.fluent_lyrics/media` — `getStatus`, `checkPermission`, `openPermissionSettings`, transport controls, `seek`
- `cc.koto.fluent_lyrics/media_events` — playback updates

Android needs the notification-listener permission. `LyricsProvider` polls it on Android. The lyrics screen shows `permission_overlay.dart` until it is granted. macOS has no equivalent permission flow; the adapter must already be prepared and bundled.

`MediaMetadata.==` ignores duration. `isSameTrack` includes duration. Fetch and cache identity follow the track fields used by `generateCacheId`, not widget equality.

## Fetch and ranking

`LyricsService.fetchLyrics` walks `SettingsService.getPriority()`. Cache is prepended when cache is enabled. Each entry is a `LyricsSource` from `LyricsSourceRegistry`. Unknown types are skipped. A new track or refresh cancels the previous fetch's HTTP client; cancellation is not shown as a provider failure.

`LyricsFetchRequest` carries title, artists, album, duration, metadata trimming, translation bias, and callbacks for status, artwork, and an early translation. Results with lyrics or `isPureMusic` are reported as candidates. `selectBetterCandidate` ranks them:

1. A pure-music result does not replace real lyrics.
2. Non-empty lyrics beat empty lyrics.
3. Rich sync beats plain sync when rich sync is enabled.
4. Synced lyrics beat unsynced lyrics.
5. Otherwise the current best stays.

Each provider declares `LyricsSourceCapabilities` in `declaredCapabilitiesFor` (`lyrics_source_registry.dart`), exposed as `LyricsSource.capabilities` and shown as tags on the priority settings cards: the sync levels it can return (`plain`, `line`, `inline`; word- and syllable-level timing both parse into `inlineParts`, so they share `inline`), whether it bundles a translation with the lyrics or fetches one on demand, and which reading tracks it ships. A declaration means "may return", not "always returns". An empty `syncLevels` marks a source that is not a lyrics catalog (`llm`); the lyrics walk never queries it. `cache` and undeclared sources use `LyricsSourceCapabilities.unknown` and are never skipped.

Before querying a source, `lyricsSkipReasonFor` (in `winner_selector.dart`) checks whether its best declared level can beat the current best under the rules above, or whether it can bundle a translation that is still missing. If neither holds, the source is not queried and `onSkipped` reports it. The candidate sheet shows it as a non-selectable card with the reason and a Fetch action. `LyricsProvider.fetchSkippedSource` calls `LyricsService.fetchLyricsFromProvider`, which queries that one source without ranking or caching; a result joins the candidate list for the user to pick. Priority order is never changed.

The translation pass also skips sources without `onDemandTranslation` before calling `checkTranslationSupport`.

`hasGoodEnoughLyricsResult` is the early-stop check: pure music, or non-empty rich/synced lyrics matching the rich-sync setting, plus a translation if translation is enabled. The provider can pause there and keep fetching the rest after the user looks at candidates.

`LyricsService.fetchTranslation` is a separate pass. It can reuse a translation bundled with the lyrics result, consult cache, or call a source that implements `fetchTranslation`. `LlmTranslationService` is OpenAI-compatible and is not a lyrics catalog. Alignment uses `translationAlignmentThreshold` and `translationCoverageThreshold` (default 80).

Provider services:

| Type | Service | Notes |
| --- | --- | --- |
| `lrclib` | `LrclibService` | Open lyrics database |
| `musixmatch` | `MusixmatchService` | Android API (`apic.musixmatch.com`, `android-player-v1.0`); token in secure storage. Placeholder tokens are not saved. 401 `renew` fetches a new token and does not replace a usable token with a placeholder |
| `netease` | `NeteaseService` | EAPI search; can return reading tracks |
| `qqmusic` | `QQMusicService` | Signed `musics.fcg` search; encrypted lyric payload in `qqmusic_lyric_decoder.dart`; word-level kana |
| `unison` | `UnisonService` | `GET unison.betterlyrics.org/lyrics` (song, main artist, album, duration); TTML via `ttml_parser.dart`, LRC, or plain. 404 `NOT_FOUND` is empty, not a failure. Unison's terms require a linked credit next to the lyrics, so the result carries `sourceUrl` (song page) and `contributorUrl` (curator page), persisted in `LyricCache`, and `_LyricsInfoLine` renders "Lyrics from Unison · submitted by NAME" with both links. Never relabel these lyrics as another provider. LRC may use `[start~end]` line headers and `<end><start>` word-tag pairs, which `UnisonService` parses itself. Results with `sourceUrl` are excluded from Richify as target and as source (`RichifyHelper.isEligible`) |
| `cache` | `LyricsCacheService` | Isar, not a network source |
| `llm` | `LlmTranslationService` | Translation only |

`lyricProviderTypeFromSource` maps display names such as `Netease Music` and `QQ Music` back to the enum. Cached rows strip a trailing `(cached)` before that mapping. Keep those strings stable or update both sides.

## Models

`Lyric` is one line: start, optional end, text, optional `inlineParts` (word-level times), optional translation, optional furigana `annotations`, and optional `backgroundParts`.

`backgroundParts` is a separate background-vocal track with its own word timing. It is never part of `text` or `inlineParts`. `TtmlParser` routes TTML `ttm:role="x-bg"` spans into it; a line that has only background spans is promoted to a normal line. The track is persisted in `LyricCache` (`LyricItem.backgroundParts`), converted by `ZhConversionService` like the main line, and not annotated with furigana. `Lyric.effectiveEndTime` is the later of `endTime` and the last background part end. `LyricBackgroundLine` (a `part` of `lyric_line.dart`) renders it as a smaller, dimmer sub line under the main text.

`LyricsResult` is one provider payload: lines, source label, sync flags, credits, artwork URLs, optional `LyricsReading` (`kana` or `romaji`), language, and translation fields. `translation: true` means this result is a translation payload rather than the primary lyrics.

`LyricsResult.trim()` drops leading and trailing blank lines and collapses consecutive blanks. `copyWith` does not. Callers that want padding preserved must not run the result through `trim()`.

## Cache

Isar database name is `lyrics_cache`. Collections live in `lib/models/lyric_cache.dart` (`LyricCache`, `TranslationCache`, `ReadingCache`, `ReadingCandidateCache`, and the embedded item types). `lib/models/lyric_cache.g.dart` is generated.

Cache id is `sha256(title|artists|album|durationSeconds)` plus `_rich` or `_std`. Lookup tries rich first, then standard. Artwork images are a separate file cache under `libCachedImageData`, via `CacheHelper`, not Isar.

## Display pipeline

`LyricsProvider.lyrics` asks `LyricsDisplayPipeline` for the painted lines. Before paint it can:

- convert Chinese script through `ZhConversionService` (`off`, `zh_CN` / `t2s`, `zh_TW` / `s2twp`, `zh_HK` / `s2hk`)
- skip conversion for languages in `zhConversionIgnoredLanguages` (default `ja`), decided per song so a track is never half-converted
- attach readings from the provider track, with `annotationBias` controlling pairing
- repair rich-sync inline parts when those experimental fixes are on

Rendering is split across `lib/widgets/screen/lyrics/` (`lyrics_list`, `lyrics_header`, `lyrics_background`, `lyrics_control_area`, `lyrics_candidate_sheet`) and `lib/widgets/lyric_line.dart` (with its `part` `lyric_background_line.dart` for the background-vocal sub line) / `ruby_text.dart`. `lib/screens/lyrics_screen.dart` still owns layout and a few private section widgets. Prefer new lyrics UI in `lib/widgets/screen/lyrics/` instead of growing the screen file.

Position for highlighting comes from the media service, plus global and per-track offset. `currentPositionNotifier` updates on every position tick. `positionResyncNotifier` fires when the highlighted line changes, when playback seeks backward, or when a tick jumps by more than 400 ms. The list uses that signal to resnap instead of rebuilding on every tick.

## Settings

`Setting<T>` records `current`, `defaultValue`, and `changed`. Defaults live only in `AppDefaults`. Persistence keys live in `PrefSettings`; `SettingsService` reads and writes that table. `LyricsProviderSettings` mirrors `PrefSettings.mirrored` and exposes getters for the UI. Display transforms live in `LyricsDisplayPipeline`. The fetch methods live in `lyrics_provider_fetch.dart`.

The LLM API key and Musixmatch token are `PrefSetting.secure`. They are stored with `flutter_secure_storage`: Android Keystore, the macOS login keychain (`usesDataProtectionKeychain: false`, so no Keychain Sharing entitlement), and Linux libsecret. A real value left in SharedPreferences is copied on the next successful read and then deleted. The dummy API key is not stored. A Musixmatch placeholder (`null`, any all-zero token, or an `UpgradeOnly` stub) is not stored and is deleted on the next successful read. If the store cannot be opened, the read is a failure: the plaintext copy is not used and is not deleted. Diagnostics report only whether a secret is configured and whether secure storage was available.

Changing a setting should update prefs and notify listeners. Reset actions compare against `AppDefaults`, not a second copy of the default buried in a widget.

## Chinese conversion

`hook/build.dart` builds `libopencc` from `third_party/opencc` and exposes it as a dynamic native asset named `services/opencc/opencc_bindings.dart`. App builds do not run OpenCC's dictionary compiler; they load the text dictionaries generated into `assets/opencc/`.

`ZhConversionService` extracts those assets, opens one `ZhConverter` per config, and registers the OpenCC license with `LicenseRegistry`. `ZhConversion` is the pure line/part/annotation walker used by tests.

Japanese text is detected in `lib/utils/script_detector.dart` before conversion. Do not run OpenCC over kana/kanji lyrics by default.

## Desktop extras

`TrayService` mirrors now-playing, candidate lists, and a few provider actions (select candidate, refetch, mark pure music, skip translation). It is Linux/macOS only.

`LyricsStreamWriter` writes the current lyric and translation to plain files so desktop users can `tail -F` them into a status bar or OBS. It is not started on Android, on purpose, to avoid storage permission prompts.

## UI map

| Area | Route / shell | Controls |
| --- | --- | --- |
| Now playing | `LyricsScreen` | `lib/widgets/screen/lyrics/` |
| Settings hub | `SettingsScreen` | destination list |
| Priority, display, translation, lyric config, cache, misc, language | `lib/screens/settings/` | matching `*_section.dart` |
| About | `AboutScreen` plus `lib/screens/about/` | contributors, diagnostics, provider blurbs |

Settings sections should stay free of fetch logic. They call provider setters and read `Setting<T>`.
