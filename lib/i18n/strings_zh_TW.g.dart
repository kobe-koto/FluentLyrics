///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class TranslationsZhTw extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsZhTw({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.zhTw,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver);

	/// Metadata for the translations of <zh-TW>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	late final TranslationsZhTw _root = this; // ignore: unused_field

	@override 
	TranslationsZhTw $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsZhTw(meta: meta ?? this.$meta);

	// Translations
	@override late final Translations$language$zh_TW language = Translations$language$zh_TW.internal(_root);
	@override late final Translations$common$zh_TW common = Translations$common$zh_TW.internal(_root);
	@override late final Translations$settings$zh_TW settings = Translations$settings$zh_TW.internal(_root);
	@override late final Translations$about$zh_TW about = Translations$about$zh_TW.internal(_root);
	@override late final Translations$lyrics$zh_TW lyrics = Translations$lyrics$zh_TW.internal(_root);
	@override late final Translations$permission$zh_TW permission = Translations$permission$zh_TW.internal(_root);
	@override late final Translations$candidateSheet$zh_TW candidateSheet = Translations$candidateSheet$zh_TW.internal(_root);
}

// Path: language
class Translations$language$zh_TW extends Translations$language$en {
	Translations$language$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get name => '繁體中文';
	@override String get english => '英文';
	@override String get chineseSimplified => '簡體中文';
	@override String get chineseTraditional => '繁體中文';
}

// Path: common
class Translations$common$zh_TW extends Translations$common$en {
	Translations$common$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get cancel => '取消';
	@override String get clearAll => '全部清除';
	@override String get reset => '重設';
}

// Path: settings
class Translations$settings$zh_TW extends Translations$settings$en {
	Translations$settings$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '設定';
	@override String get secureStorageReadFailed => '無法開啟安全儲存，已儲存的金鑰沒有被讀取。儲存可用後請重新啟動應用程式。';
	@override String get secureStorageReadFailedLinux => '無法開啟安全儲存，已儲存的金鑰沒有被讀取。請解鎖 GNOME Keyring 或 KWallet，然後重新啟動應用程式。';
	@override String get secureStorageWriteFailed => '無法寫入安全儲存，金鑰沒有被儲存。';
	@override String get secureStorageWriteFailedLinux => '無法寫入安全儲存。請解鎖 GNOME Keyring 或 KWallet 後再試。';
	@override late final Translations$settings$language$zh_TW language = Translations$settings$language$zh_TW.internal(_root);
	@override late final Translations$settings$appearance$zh_TW appearance = Translations$settings$appearance$zh_TW.internal(_root);
	@override late final Translations$settings$destinations$zh_TW destinations = Translations$settings$destinations$zh_TW.internal(_root);
	@override late final Translations$settings$display$zh_TW display = Translations$settings$display$zh_TW.internal(_root);
	@override late final Translations$settings$translation$zh_TW translation = Translations$settings$translation$zh_TW.internal(_root);
	@override late final Translations$settings$lyricConfig$zh_TW lyricConfig = Translations$settings$lyricConfig$zh_TW.internal(_root);
	@override late final Translations$settings$cache$zh_TW cache = Translations$settings$cache$zh_TW.internal(_root);
	@override late final Translations$settings$experimental$zh_TW experimental = Translations$settings$experimental$zh_TW.internal(_root);
	@override late final Translations$settings$priority$zh_TW priority = Translations$settings$priority$zh_TW.internal(_root);
	@override late final Translations$settings$misc$zh_TW misc = Translations$settings$misc$zh_TW.internal(_root);
	@override late final Translations$settings$appBar$zh_TW appBar = Translations$settings$appBar$zh_TW.internal(_root);
	@override late final Translations$settings$version$zh_TW version = Translations$settings$version$zh_TW.internal(_root);
}

// Path: about
class Translations$about$zh_TW extends Translations$about$en {
	Translations$about$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '關於';
	@override String get subtitle => '專案詳情、致謝、授權與連結';
	@override String get tagline => '專注歌詞，精準同步';
	@override String version({required Object version, required Object build}) => '版本 ${version} + ${build}';
	@override String debugVersion({required Object version, required Object build}) => '開發版，基於 ${version} + ${build}';
	@override String get project => '專案';
	@override String get sourceCode => '原始碼';
	@override String get sourceCodeSubtitle => '在 GitHub 上瀏覽專案';
	@override String get releaseNotes => '發行說明';
	@override String get releaseNotesSubtitle => '查看最新變更';
	@override String get reportIssue => '回報問題';
	@override String get reportIssueSubtitle => '協助改進 Fluent Lyrics';
	@override String get credits => '致謝與歌詞來源';
	@override String get contributors => '貢獻者';
	@override String get contributorsSubtitle => '協助改進專案的朋友們';
	@override late final Translations$about$contributorsPage$zh_TW contributorsPage = Translations$about$contributorsPage$zh_TW.internal(_root);
	@override String get lyricsProviders => '歌詞來源';
	@override String get lyricsProvidersSubtitle => 'Fluent Lyrics 使用的服務';
	@override late final Translations$about$providers$zh_TW providers = Translations$about$providers$zh_TW.internal(_root);
	@override String get legal => '法律資訊';
	@override String get openSourceLicenses => '開源授權';
	@override String get openSourceLicensesSubtitle => 'Flutter 與第三方依賴的授權資訊';
	@override late final Translations$about$licensesPage$zh_TW licensesPage = Translations$about$licensesPage$zh_TW.internal(_root);
	@override String get diagnostics => '複製診斷資訊';
	@override String get diagnosticsSubtitle => '複製版本和平台資訊，不包含金鑰';
	@override String get diagnosticsCopied => '診斷資訊已複製';
	@override late final Translations$about$diagnosticsPage$zh_TW diagnosticsPage = Translations$about$diagnosticsPage$zh_TW.internal(_root);
	@override String get linkUnavailable => '無法開啟此連結';
	@override String get builtWith => '使用 Flutter 建置';
	@override String get trademarks => '各歌詞提供者的名稱與標誌均為其各自所有者的商標，Fluent Lyrics 與其無關聯。LLM 圖示來自 Font Awesome Free（CC BY 4.0）。';
}

// Path: lyrics
class Translations$lyrics$zh_TW extends Translations$lyrics$en {
	Translations$lyrics$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get noMedia => '未在播放';
	@override String get waitForMusic => '等待音樂...';
	@override String get clearCacheTooltip => '清除快取並重新載入';
	@override String get settingsTooltip => '設定';
	@override String get chooseLyricsTooltip => '選擇歌詞';
	@override String get noLyricsFound => '未找到本曲目的歌詞';
	@override String get startPlaying => '請開始播放音樂';
	@override String get pureMusic => '純音樂 / 器樂';
	@override late final Translations$lyrics$info$zh_TW info = Translations$lyrics$info$zh_TW.internal(_root);
}

// Path: permission
class Translations$permission$zh_TW extends Translations$permission$en {
	Translations$permission$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '需要通知存取權限';
	@override String get description => 'Fluent Lyrics 需要通知存取權限以從其他應用讀取媒體中繼資料。';
	@override String get grantAccess => '授予權限';
	@override String get alreadyGranted => '已授權？點這裡立即重新偵測。';
}

// Path: candidateSheet
class Translations$candidateSheet$zh_TW extends Translations$candidateSheet$en {
	Translations$candidateSheet$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '歌詞選擇器';
	@override String get lyricsTab => '歌詞';
	@override String get translationTab => '翻譯';
	@override String get searchingProviders => '正在搜尋來源...';
	@override String get noCandidates => '未找到候選項';
	@override String get refreshLyrics => '重新整理歌詞';
	@override String get markAsPureMusic => '標記為純音樂';
	@override String get searchingTranslations => '正在搜尋翻譯...';
	@override String get noAlternatives => '未找到候選項';
	@override String get refreshTranslations => '重新整理翻譯';
	@override String get markAsSkipped => '標記為略過';
	@override String get syncInstrumental => '純音樂';
	@override String get syncRich => 'Rich Sync';
	@override String get syncSynced => '已同步';
	@override String get syncPlain => '純文字';
	@override String get noLyricsPreview => '(無歌詞)';
	@override String get noTranslationPreview => '(無預覽)';
	@override String get chooseRichSource => '選擇 Rich Sync 來源';
	@override String richLines({required Object count}) => '${count} 個 rich 行';
	@override String get instrumentalTrack => '純音樂曲目';
	@override String lines({required Object count}) => '${count} 行';
	@override String get unknownProvider => '未知';
	@override String get richify => 'Richify';
	@override String get syncFailed => '失敗';
	@override String get notUsable => '不可使用';
	@override String get skipped => '已略過';
	@override String skippedReason({required Object offered, required Object current}) => '此來源最多提供${offered}，目前結果已是${current}。';
	@override String skippedReasonNoTranslation({required Object offered, required Object current}) => '此來源最多提供${offered}，且不附帶翻譯；目前結果已是${current}。';
	@override String get fetchSkipped => '取得';
	@override String get fetchingSkipped => '取得中…';
	@override String get skippedEmpty => '此來源未找到歌詞。';
}

// Path: settings.language
class Translations$settings$language$zh_TW extends Translations$settings$language$en {
	Translations$settings$language$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '語言';
	@override String get subtitle => '選擇介面語言';
	@override String get system => '跟隨系統';
}

// Path: settings.appearance
class Translations$settings$appearance$zh_TW extends Translations$settings$appearance$en {
	Translations$settings$appearance$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '外觀';
	@override String get subtitle => '淺色、深色或純黑主題';
	@override String get description => '套用於設定與關於頁面，歌詞頁面始終維持深色。';
	@override String get system => '跟隨系統';
	@override String get light => '淺色';
	@override String get dark => '深色';
	@override String get pureBlack => '純黑背景';
	@override String get pureBlackDescription => '深色模式下使用純黑背景，適合 OLED 螢幕';
}

// Path: settings.destinations
class Translations$settings$destinations$zh_TW extends Translations$settings$destinations$en {
	Translations$settings$destinations$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override late final Translations$settings$destinations$priority$zh_TW priority = Translations$settings$destinations$priority$zh_TW.internal(_root);
	@override late final Translations$settings$destinations$display$zh_TW display = Translations$settings$destinations$display$zh_TW.internal(_root);
	@override late final Translations$settings$destinations$translation$zh_TW translation = Translations$settings$destinations$translation$zh_TW.internal(_root);
	@override late final Translations$settings$destinations$lyricConfiguration$zh_TW lyricConfiguration = Translations$settings$destinations$lyricConfiguration$zh_TW.internal(_root);
	@override late final Translations$settings$destinations$cache$zh_TW cache = Translations$settings$destinations$cache$zh_TW.internal(_root);
	@override late final Translations$settings$destinations$misc$zh_TW misc = Translations$settings$destinations$misc$zh_TW.internal(_root);
}

// Path: settings.display
class Translations$settings$display$zh_TW extends Translations$settings$display$en {
	Translations$settings$display$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get sectionTitle => '顯示設定';
	@override String get sectionDescription => '調整歌詞的顯示方式。';
	@override String get fontSize => '字型大小';
	@override String get fontSizeSubtitle => '歌詞文字的像素大小。';
	@override String get fontSizeReset => '重設為 36px';
	@override String get inactiveScale => '非活動行縮放';
	@override String get inactiveScaleSubtitle => '非高亮行的縮放比例。';
	@override String get inactiveScaleReset => '重設為 85%';
	@override String get blur => '模糊效果';
	@override String get blurSubtitle => '模糊非活動歌詞行以聚焦當前行。';
	@override String get backgroundMotion => '背景動效';
	@override String get backgroundMotionSubtitle => '對背景套用碎片化封面圖並緩慢漂移。';
	@override String get linesBefore => '活動行前顯示數';
	@override String get linesBeforeSubtitle => '自動捲動時活動行之前顯示的行數。';
	@override String get linesBeforeReset => '重設為 2';
	@override String get landscapeLeadingSpace => '橫屏活動行留白';
	@override String get landscapeLeadingSpaceSubtitle => '橫屏時活動行上方保留的留白，按螢幕高度百分比計算。直屏不使用此項（見「活動行前顯示數」）。';
	@override String get landscapeLeadingSpaceReset => '重設為 30%';
	@override String get autoResumeDelay => '自動恢復延遲';
	@override String get autoResumeDelaySubtitle => '手動捲動後,等待多少時間再恢復自動捲動。';
	@override String get autoResumeDelayReset => '重設為 5 秒';
	@override String get keepScreenOn => '螢幕常亮';
	@override String get keepScreenOnSubtitle => '歌詞畫面活躍時阻止裝置睡眠。';
	@override String get artworkMinSize => '封面最小尺寸';
	@override String get artworkMinSizeSubtitle => '拒絕媒體源提供的較短邊低於此閾值的封面，然後嘗試備選源。設為 0 則接受任意尺寸。';
	@override String get artworkMinSizeReset => '重置為 300px';
}

// Path: settings.translation
class Translations$settings$translation$zh_TW extends Translations$settings$translation$en {
	Translations$settings$translation$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get sectionTitle => '翻譯設定';
	@override String get sectionDescription => '設定翻譯相關項目。';
	@override String get enable => '啟用翻譯';
	@override String get enableSubtitle => '在可用時顯示翻譯後的歌詞。';
	@override String get highlightOnly => '僅在高亮行顯示翻譯';
	@override String get highlightOnlySubtitle => '對非活動行隱藏翻譯。';
	@override String get targetLanguageTitle => '目標語言代碼';
	@override String get targetLanguageDescription => '以逗號分隔語言代碼。應用會按指定順序嘗試尋找第一個可用的翻譯。區分大小寫。';
	@override String get targetLanguageNoteMusixmatch => '* Musixmatch 使用 "zht" 代表繁體中文，"zh" 代表簡體中文';
	@override String get targetLanguageNoteLlm => '* LLM 需要自然語言輸入，使用 "llm: [English]" 前綴來指定目標語言';
	@override String get targetLanguageNoteCJK => '* QQ 音樂和網易雲只支援 "zh_CN"';
	@override String get targetLanguageHint => '例如 en, zht, zh, jp';
	@override String get bias => '翻譯時間偏移';
	@override String get biasSubtitle => '調整翻譯行的時間偏移(毫秒)。';
	@override String get biasReset => '重設為 50ms';
	@override String get alignmentThreshold => '對齊相似度閾值';
	@override String get alignmentThresholdSubtitle => '將翻譯與原文行配對所需的最小相似度百分比。';
	@override String get alignmentThresholdReset => '重設為 80%';
	@override String get coverageThreshold => '快取覆蓋率閾值';
	@override String get coverageThresholdSubtitle => '快取翻譯需要符合目前歌詞行的最小百分比。僅當來源不同時使用。';
	@override String get coverageThresholdReset => '重設為 80%';
	@override String get llmTitle => 'LLM 設定';
	@override String get llmEndpointLabel => 'OpenAI 相容 API Base URL';
	@override String get llmEndpointHint => 'https://api.openai.com/v1';
	@override String get llmApiKeyLabel => 'API Key';
	@override String get llmModelLabel => '模型名稱';
	@override String get llmModelHint => 'openai/gpt-oss-120b';
	@override String get llmReasoningTitle => '推理強度';
	@override String get llmReasoningSubtitle => '設定模型推理強度等級。選擇 "自動" 將使用預設參數，不明確傳遞 reasoning 欄位。';
	@override String get llmReasoningNone => '無';
	@override String get llmReasoningLow => '低';
	@override String get llmReasoningMedium => '中';
	@override String get llmReasoningHigh => '高';
	@override String get llmReasoningAuto => '自動';
	@override String get llmTtftTitle => '首 token 時間';
	@override String get llmTtftSubtitle => '若模型在此時長內沒有產出任何 token，則中止。關閉表示一直等待。推理 token 也算。';
	@override String get llmMinTpsTitle => '最低 token 速率';
	@override String get llmMinTpsSubtitle => '收到首個 token 後，如果靜默時間超過 1/速率（至少 1 秒）就中止。關閉表示不限制速率。非串流介面會忽略此項。';
	@override String get llmLimitOff => '關閉';
}

// Path: settings.lyricConfig
class Translations$settings$lyricConfig$zh_TW extends Translations$settings$lyricConfig$en {
	Translations$settings$lyricConfig$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get sectionTitle => '歌詞設定';
	@override String get sectionDescription => '設定歌詞的擷取與處理方式。';
	@override String get richSync => 'Rich Sync';
	@override String get richSyncSubtitle => '啟用逐字同步。';
	@override String get richSyncThreshold => 'Rich Sync 片段閾值';
	@override String get richSyncThresholdSubtitle => '短於該時長的詞片段會整體高亮，而不播放進度擦除動畫。設為 0 則每個片段都播放動畫。';
	@override String get richSyncThresholdReset => '重設為 800ms';
	@override String get lineLeadIn => '下一行預聚焦';
	@override String get lineLeadInSubtitle => '在下一行開始前提前這麼久讓它變清晰、變亮,第一個字唱出時已經就緒。換行時間不變,上一行會平緩淡出。0 為關閉。';
	@override String get lineLeadInReset => '重設為 600ms';
	@override String get annotation => '漢字假名注音';
	@override String get annotationSubtitle => '在漢字上方以假名顯示讀音（當歌詞源提供讀音軌時；羅馬音軌會轉成假名）。';
	@override String get kanjiReadingSplit => '逐字拆分讀音';
	@override String get kanjiReadingSplitSubtitle => '借助內建詞典將詞語讀音拆分到每個漢字（勇気 → 勇ゆう、気き）。僅對提供行級讀音軌的歌詞源生效；無法乾淨拆分的讀音保留在整詞上。';
	@override String get annotationBias => '注音配對偏移';
	@override String get annotationBiasSubtitle => '讀音行與歌詞行相差多少毫秒以內仍視為同一行。歌詞源的讀音軌對齊通常不精確，容差大一些會有更多行獲得注音。';
	@override String get annotationBiasReset => '重設為 500ms';
	@override String get zhConversion => '中文簡繁轉換';
	@override String get zhConversionSubtitle => '將歌詞與譯文轉換為你選擇的中文形態。日文文本不會被轉換。';
	@override String get zhConversionOff => '關閉';
	@override String get zhConversionSimplified => '簡體中文 (zh_CN)';
	@override String get zhConversionTraditionalTaiwan => '繁體中文·台灣 (zh_TW)';
	@override String get zhConversionTraditionalHongKong => '繁體中文·香港 (zh_HK)';
	@override String get globalOffset => '全域歌詞偏移';
	@override String get globalOffsetSubtitle => '為所有歌詞設定預設偏移 (例如裝置存在音訊延遲)。';
	@override String get globalOffsetReset => '重設為 0 秒';
	@override String get trimTitle => '修剪中繼資料行';
	@override String get trimSubtitle => '嘗試從選定來源中移除製作人員/中繼資料行。';
}

// Path: settings.cache
class Translations$settings$cache$zh_TW extends Translations$settings$cache$en {
	Translations$settings$cache$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get sectionTitle => '快取管理';
	@override String get sectionDescription => '管理本機歌詞儲存。';
	@override String get lyricsCacheTitle => '歌詞快取';
	@override String get lyricsCacheDescription => '清除快取將強制應用重新搜尋歌詞。';
	@override String lyricsCacheStats({required Object count, required Object size}) => '${count} 項，${size} (估算)';
	@override String get clearDialogTitle => '清除快取';
	@override String get clearDialogContent => '確定要清除所有已快取的歌詞嗎?';
	@override String get cleared => '快取已清除';
	@override String get clearLyricsCacheButton => '清除所有歌詞快取';
	@override String get artworkCacheTitle => '封面快取';
	@override String get artworkCacheDescription => '清除快取將強制應用重新下載封面。';
	@override String artworkCacheStats({required Object count, required Object size}) => '${count} 項，${size}';
	@override String get artworkClearDialogTitle => '清除封面快取';
	@override String get artworkClearDialogContent => '確定要清除所有已快取的封面嗎？';
	@override String get artworkCleared => '封面快取已清除';
	@override String get clearArtworkCacheButton => '清除所有封面快取';
	@override String get kanjiDictTitle => '漢字讀音詞典';
	@override String get kanjiDictDescription => '供逐字拆分讀音使用。重新載入會從內建詞典重新解壓；清除會刪除已解壓的副本（下次使用時自動恢復）。';
	@override String kanjiDictStats({required Object version, required Object size}) => '${version}，${size}';
	@override String get kanjiDictMissing => '未安裝';
	@override String get kanjiDictReloadButton => '重新載入詞典';
	@override String get kanjiDictClearButton => '清除詞典';
	@override String get kanjiDictDownloadButton => '下載最新版（EDRDG）';
	@override String get kanjiDictReloaded => '詞典已重新載入';
	@override String get kanjiDictCleared => '詞典已清除';
	@override String get kanjiDictDownloading => '正在下載詞典……';
	@override String kanjiDictDownloaded({required Object version}) => '詞典已更新至 ${version}';
	@override String get kanjiDictDownloadFailed => '下載失敗；已保留目前詞典';
	@override String get openFailedTitle => '歌詞快取無法開啟';
	@override String openFailedBody({required Object error}) => '${error}\n\n既有快取沒有被改動。只有在你確定要捨棄已儲存的歌詞時才重建。';
	@override String get rebuild => '重建快取';
	@override String get continueWithout => '不使用快取並繼續';
}

// Path: settings.experimental
class Translations$settings$experimental$zh_TW extends Translations$settings$experimental$en {
	Translations$settings$experimental$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get sectionTitle => '實驗性';
	@override String get sectionDescription => '試用新功能，部分可能不穩定。';
	@override String get richInlineFix => 'Rich 字型大小錯位修正';
	@override String get richInlineFixSubtitle => '為 rich inline 歌詞啟用字型大小調整 (除以 0.9)。可修復某些字型或裝置上的對齊問題。';
	@override String get annotationFix => '注音漢字字型大小錯位修正';
	@override String get annotationFixSubtitle => '對有注音（ruby）標註的普通歌詞行中的漢字啟用字型大小調整（除以 0.9）。當注音基字比周圍假名更小時使用。';
	@override String get lineWideRichWipe => '整行逐字擦除';
	@override String get lineWideRichWipeSubtitle => '高亮以一道柔和的光帶掃過整行,而非逐詞獨立擦除。掃過速度跟隨每個字的時長,字元在光帶經過時逐個上浮,長音會輕微放大並發光。';
	@override String get stripTimestamps => '渲染前清除全部時間戳';
	@override String get stripTimestampsSubtitle => '渲染前清掉行和逐字時間戳，讓已同步歌詞走非同步路徑。不會改動快取或已下載的歌詞。';
}

// Path: settings.priority
class Translations$settings$priority$zh_TW extends Translations$settings$priority$en {
	Translations$settings$priority$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get sectionTitle => '歌詞來源';
	@override String get sectionDescription => '調整來源順序以決定優先從哪裡擷取歌詞。拖到 "已停用區域" 下方即可停用。Musixmatch 需要 User Token。';
	@override String get lyricsCacheTitle => '歌詞快取';
	@override String get lyricsCacheSubtitle => '啟用時始終優先';
	@override String get disabledArea => '已停用區域';
	@override String get updated => '優先序已更新';
	@override String get cacheEnabled => '快取已啟用';
	@override String get cacheDisabled => '快取已停用';
	@override late final Translations$settings$priority$providers$zh_TW providers = Translations$settings$priority$providers$zh_TW.internal(_root);
	@override late final Translations$settings$priority$capabilities$zh_TW capabilities = Translations$settings$priority$capabilities$zh_TW.internal(_root);
	@override String get openWebsite => '開啟官網';
	@override String get musixmatchTitle => 'Musixmatch Token';
	@override String get musixmatchSubtitle => 'Musixmatch 來源所必需。';
	@override String get musixmatchHint => '輸入你的 User Token';
	@override String get getNewToken => '取得新 Token';
	@override String get tokenSaved => 'Token 已儲存';
	@override String get tokenAcquired => '已取得新 Token';
	@override String get tokenFailed => '取得新 Token 失敗';
}

// Path: settings.misc
class Translations$settings$misc$zh_TW extends Translations$settings$misc$en {
	Translations$settings$misc$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get sectionTitle => '雜項';
	@override String get sectionDescription => '雜項選項。';
	@override String get tray => '系統匣圖示';
	@override String get traySubtitle => '在系統匣顯示 Fluent Lyrics 圖示，提供快速顯隱和結束操作。Linux 使用 StatusNotifierItem；GNOME 可能需要 AppIndicator 擴充功能。';
	@override String get hideToTray => '關閉時隱藏到系統匣';
	@override String get hideToTraySubtitle => '關閉主視窗時隱藏到系統匣而非結束。背景仍會繼續擷取歌詞與翻譯;隱藏時 UI 繪製暫停。請使用系統匣選單結束。';
	@override String get unsupported => '目前平台暫無此類選項 — 系統匣和歌詞輸出僅在 Linux 和 macOS 桌面端可用。';
	@override String get streamTitle => '歌詞輸出';
	@override String get streamDescription => '隨播放進度將目前演唱的歌詞行附加寫入純文字檔案。翻譯檔案與歌詞檔案逐行對應；無翻譯的行寫為空行，便於外部工具依行號索引。留空即可停用對應輸出 — 之前的檔案 (若由 Fluent Lyrics 建立) 將被刪除。';
	@override String get lyricsPathLabel => '歌詞檔案路徑';
	@override String get translationPathLabel => '翻譯檔案路徑';
}

// Path: settings.appBar
class Translations$settings$appBar$zh_TW extends Translations$settings$appBar$en {
	Translations$settings$appBar$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get lyricsConfiguration => '歌詞設定';
}

// Path: settings.version
class Translations$settings$version$zh_TW extends Translations$settings$version$en {
	Translations$settings$version$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String label({required Object version}) => 'Fluent Lyrics ${version}';
}

// Path: about.contributorsPage
class Translations$about$contributorsPage$zh_TW extends Translations$about$contributorsPage$en {
	Translations$about$contributorsPage$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get loadFailed => '無法從 GitHub 取得貢獻者';
	@override String get retry => '重試';
	@override String get empty => '目前沒有貢獻者';
	@override String contributions({required Object count}) => '${count} 次貢獻';
}

// Path: about.providers
class Translations$about$providers$zh_TW extends Translations$about$providers$en {
	Translations$about$providers$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override late final Translations$about$providers$musixmatch$zh_TW musixmatch = Translations$about$providers$musixmatch$zh_TW.internal(_root);
	@override late final Translations$about$providers$netease$zh_TW netease = Translations$about$providers$netease$zh_TW.internal(_root);
	@override late final Translations$about$providers$qqmusic$zh_TW qqmusic = Translations$about$providers$qqmusic$zh_TW.internal(_root);
	@override late final Translations$about$providers$lrclib$zh_TW lrclib = Translations$about$providers$lrclib$zh_TW.internal(_root);
	@override late final Translations$about$providers$unison$zh_TW unison = Translations$about$providers$unison$zh_TW.internal(_root);
	@override late final Translations$about$providers$llm$zh_TW llm = Translations$about$providers$llm$zh_TW.internal(_root);
}

// Path: about.licensesPage
class Translations$about$licensesPage$zh_TW extends Translations$about$licensesPage$en {
	Translations$about$licensesPage$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get all => '全部';
	@override String get others => '其他';
	@override String get mixed => '混合';
	@override String entriesLabel({required Object count}) => '${count} 個項目';
	@override String get empty => '暫無授權資訊';
}

// Path: about.diagnosticsPage
class Translations$about$diagnosticsPage$zh_TW extends Translations$about$diagnosticsPage$en {
	Translations$about$diagnosticsPage$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '自檢資訊';
	@override String get copy => '複製自檢資訊';
	@override String get copied => '自檢資訊已複製';
	@override String get automaticCopySuccess => '自檢資訊已自動複製';
	@override String get automaticCopyFailed => '自動複製失敗，請點擊按鈕重試';
	@override String get copyFailed => '無法複製自檢資訊';
	@override String get includeConfiguration => '包含目前設定';
	@override String get includeConfigurationSubtitle => '包含 provider 順序和應用程式設定，不包含金鑰與檔案路徑';
}

// Path: lyrics.info
class Translations$lyrics$info$zh_TW extends Translations$lyrics$info$en {
	Translations$lyrics$info$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String source({required Object value}) => '來源：${value}';
	@override String writtenBy({required Object value}) => '作詞：${value}';
	@override String composer({required Object value}) => '作曲：${value}';
	@override String contributor({required Object value}) => '貢獻者：${value}';
	@override String copyright({required Object value}) => '版權：${value}';
	@override String translationProvider({required Object value}) => '翻譯來源：${value}';
	@override String translationContributor({required Object value}) => '翻譯貢獻者：${value}';
	@override String lyricsFrom({required Object value}) => '歌詞來自 ${value}';
	@override String submittedBy({required Object value}) => '由 ${value} 提交';
}

// Path: settings.destinations.priority
class Translations$settings$destinations$priority$zh_TW extends Translations$settings$destinations$priority$en {
	Translations$settings$destinations$priority$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '歌詞來源';
	@override String get subtitle => '調整順序、啟用/停用、Musixmatch token';
}

// Path: settings.destinations.display
class Translations$settings$destinations$display$zh_TW extends Translations$settings$destinations$display$en {
	Translations$settings$destinations$display$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '顯示';
	@override String get subtitle => '字型大小、模糊、背景動效、捲動行為';
}

// Path: settings.destinations.translation
class Translations$settings$destinations$translation$zh_TW extends Translations$settings$destinations$translation$en {
	Translations$settings$destinations$translation$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '翻譯';
	@override String get subtitle => '翻譯目標語言、LLM 設定、對齊';
}

// Path: settings.destinations.lyricConfiguration
class Translations$settings$destinations$lyricConfiguration$zh_TW extends Translations$settings$destinations$lyricConfiguration$en {
	Translations$settings$destinations$lyricConfiguration$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '歌詞設定';
	@override String get subtitle => 'Rich sync、偏移、中繼資料修剪';
}

// Path: settings.destinations.cache
class Translations$settings$destinations$cache$zh_TW extends Translations$settings$destinations$cache$en {
	Translations$settings$destinations$cache$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '快取管理';
	@override String get subtitle => '清除歌詞與封面快取';
}

// Path: settings.destinations.misc
class Translations$settings$destinations$misc$zh_TW extends Translations$settings$destinations$misc$en {
	Translations$settings$destinations$misc$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '雜項';
	@override String get subtitle => '系統匣與其他雜項選項';
}

// Path: settings.priority.providers
class Translations$settings$priority$providers$zh_TW extends Translations$settings$priority$providers$en {
	Translations$settings$priority$providers$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get lrclibName => 'LRCLIB';
	@override String get musixmatchName => 'Musixmatch';
	@override String get neteaseName => '網易雲音樂';
	@override String get qqmusicName => 'QQ 音樂';
	@override String get kugouName => '酷狗音樂';
	@override String get youtubeMusicName => 'YouTube Music';
	@override String get unisonName => 'Unison';
	@override String get llmName => 'LLM 翻譯';
	@override String get cacheName => '快取';
}

// Path: settings.priority.capabilities
class Translations$settings$priority$capabilities$zh_TW extends Translations$settings$priority$capabilities$en {
	Translations$settings$priority$capabilities$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get plain => '純文字';
	@override String get line => '已同步';
	@override String get inline => 'Rich Sync';
	@override String get translation => '翻譯';
	@override String get kana => '假名';
	@override String get romaji => '羅馬音';
	@override String get cached => '已快取的結果';
}

// Path: about.providers.musixmatch
class Translations$about$providers$musixmatch$zh_TW extends Translations$about$providers$musixmatch$en {
	Translations$about$providers$musixmatch$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get name => 'Musixmatch';
	@override String get description => '歌詞目錄與翻譯資料';
}

// Path: about.providers.netease
class Translations$about$providers$netease$zh_TW extends Translations$about$providers$netease$en {
	Translations$about$providers$netease$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get name => '網易雲音樂';
	@override String get description => '來自網易雲音樂的歌詞與翻譯資料';
}

// Path: about.providers.qqmusic
class Translations$about$providers$qqmusic$zh_TW extends Translations$about$providers$qqmusic$en {
	Translations$about$providers$qqmusic$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get name => 'QQ 音樂';
	@override String get description => '來自 QQ 音樂的歌詞與翻譯資料';
}

// Path: about.providers.lrclib
class Translations$about$providers$lrclib$zh_TW extends Translations$about$providers$lrclib$en {
	Translations$about$providers$lrclib$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get name => 'LRCLIB';
	@override String get description => '開放歌詞資料庫';
}

// Path: about.providers.unison
class Translations$about$providers$unison$zh_TW extends Translations$about$providers$unison$en {
	Translations$about$providers$unison$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get name => 'Unison';
	@override String get description => '社群提交的歌詞資料庫';
}

// Path: about.providers.llm
class Translations$about$providers$llm$zh_TW extends Translations$about$providers$llm$en {
	Translations$about$providers$llm$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get name => 'LLM 翻譯';
	@override String get description => '透過 OpenAI 相容 API 提供的選用翻譯';
}
