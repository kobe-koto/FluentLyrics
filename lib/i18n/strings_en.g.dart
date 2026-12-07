///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsEn = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  );

	/// Metadata for the translations of <en>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations
	late final Translations$language$en language = Translations$language$en.internal(_root);
	late final Translations$common$en common = Translations$common$en.internal(_root);
	late final Translations$settings$en settings = Translations$settings$en.internal(_root);
	late final Translations$about$en about = Translations$about$en.internal(_root);
	late final Translations$lyrics$en lyrics = Translations$lyrics$en.internal(_root);
	late final Translations$permission$en permission = Translations$permission$en.internal(_root);
	late final Translations$candidateSheet$en candidateSheet = Translations$candidateSheet$en.internal(_root);
}

// Path: language
class Translations$language$en {
	Translations$language$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'English'
	String get name => 'English';

	/// en: 'English'
	String get english => 'English';

	/// en: 'Simplified Chinese'
	String get chineseSimplified => 'Simplified Chinese';

	/// en: 'Traditional Chinese'
	String get chineseTraditional => 'Traditional Chinese';
}

// Path: common
class Translations$common$en {
	Translations$common$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'CANCEL'
	String get cancel => 'CANCEL';

	/// en: 'CLEAR ALL'
	String get clearAll => 'CLEAR ALL';

	/// en: 'Reset'
	String get reset => 'Reset';
}

// Path: settings
class Translations$settings$en {
	Translations$settings$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Settings'
	String get title => 'Settings';

	/// en: 'Couldn't open secure storage, so the saved secret was not loaded. Restart the app once storage is available.'
	String get secureStorageReadFailed => 'Couldn\'t open secure storage, so the saved secret was not loaded. Restart the app once storage is available.';

	/// en: 'Couldn't open secure storage, so the saved secret was not loaded. Unlock GNOME Keyring or KWallet, then restart the app.'
	String get secureStorageReadFailedLinux => 'Couldn\'t open secure storage, so the saved secret was not loaded. Unlock GNOME Keyring or KWallet, then restart the app.';

	/// en: 'Couldn't save to secure storage. The secret was not stored.'
	String get secureStorageWriteFailed => 'Couldn\'t save to secure storage. The secret was not stored.';

	/// en: 'Couldn't save to secure storage. Unlock GNOME Keyring or KWallet and try again.'
	String get secureStorageWriteFailedLinux => 'Couldn\'t save to secure storage. Unlock GNOME Keyring or KWallet and try again.';

	late final Translations$settings$language$en language = Translations$settings$language$en.internal(_root);
	late final Translations$settings$appearance$en appearance = Translations$settings$appearance$en.internal(_root);
	late final Translations$settings$destinations$en destinations = Translations$settings$destinations$en.internal(_root);
	late final Translations$settings$display$en display = Translations$settings$display$en.internal(_root);
	late final Translations$settings$translation$en translation = Translations$settings$translation$en.internal(_root);
	late final Translations$settings$lyricConfig$en lyricConfig = Translations$settings$lyricConfig$en.internal(_root);
	late final Translations$settings$cache$en cache = Translations$settings$cache$en.internal(_root);
	late final Translations$settings$experimental$en experimental = Translations$settings$experimental$en.internal(_root);
	late final Translations$settings$priority$en priority = Translations$settings$priority$en.internal(_root);
	late final Translations$settings$misc$en misc = Translations$settings$misc$en.internal(_root);
	late final Translations$settings$appBar$en appBar = Translations$settings$appBar$en.internal(_root);
	late final Translations$settings$version$en version = Translations$settings$version$en.internal(_root);
}

// Path: about
class Translations$about$en {
	Translations$about$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'About'
	String get title => 'About';

	/// en: 'Project details, credits, licenses, and links'
	String get subtitle => 'Project details, credits, licenses, and links';

	/// en: 'Focused lyrics, synced well'
	String get tagline => 'Focused lyrics, synced well';

	/// en: 'Version {{version}} + {{build}}'
	String version({required Object version, required Object build}) => 'Version ${version} + ${build}';

	/// en: 'dev, parent {{version}} + {{build}}'
	String debugVersion({required Object version, required Object build}) => 'dev, parent ${version} + ${build}';

	/// en: 'Project'
	String get project => 'Project';

	/// en: 'Source code'
	String get sourceCode => 'Source code';

	/// en: 'Browse the project on GitHub'
	String get sourceCodeSubtitle => 'Browse the project on GitHub';

	/// en: 'Release notes'
	String get releaseNotes => 'Release notes';

	/// en: 'See what is new'
	String get releaseNotesSubtitle => 'See what is new';

	/// en: 'Report an issue'
	String get reportIssue => 'Report an issue';

	/// en: 'Help improve Fluent Lyrics'
	String get reportIssueSubtitle => 'Help improve Fluent Lyrics';

	/// en: 'Credits & Providers'
	String get credits => 'Credits & Providers';

	/// en: 'Contributors'
	String get contributors => 'Contributors';

	/// en: 'People who help improve the project'
	String get contributorsSubtitle => 'People who help improve the project';

	late final Translations$about$contributorsPage$en contributorsPage = Translations$about$contributorsPage$en.internal(_root);

	/// en: 'Lyrics providers'
	String get lyricsProviders => 'Lyrics providers';

	/// en: 'Services used by Fluent Lyrics'
	String get lyricsProvidersSubtitle => 'Services used by Fluent Lyrics';

	late final Translations$about$providers$en providers = Translations$about$providers$en.internal(_root);

	/// en: 'Legal'
	String get legal => 'Legal';

	/// en: 'Open-source licenses'
	String get openSourceLicenses => 'Open-source licenses';

	/// en: 'Flutter and third-party package notices'
	String get openSourceLicensesSubtitle => 'Flutter and third-party package notices';

	late final Translations$about$licensesPage$en licensesPage = Translations$about$licensesPage$en.internal(_root);

	/// en: 'Copy diagnostic info'
	String get diagnostics => 'Copy diagnostic info';

	/// en: 'Version and platform details without secrets'
	String get diagnosticsSubtitle => 'Version and platform details without secrets';

	/// en: 'Diagnostic info copied'
	String get diagnosticsCopied => 'Diagnostic info copied';

	late final Translations$about$diagnosticsPage$en diagnosticsPage = Translations$about$diagnosticsPage$en.internal(_root);

	/// en: 'Unable to open this link'
	String get linkUnavailable => 'Unable to open this link';

	/// en: 'Built with Flutter'
	String get builtWith => 'Built with Flutter';

	/// en: 'Provider names and logos are trademarks of their respective owners; Fluent Lyrics is not affiliated with them. LLM icon from Font Awesome Free (CC BY 4.0).'
	String get trademarks => 'Provider names and logos are trademarks of their respective owners; Fluent Lyrics is not affiliated with them. LLM icon from Font Awesome Free (CC BY 4.0).';
}

// Path: lyrics
class Translations$lyrics$en {
	Translations$lyrics$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'No Media Playing'
	String get noMedia => 'No Media Playing';

	/// en: 'Wait for music...'
	String get waitForMusic => 'Wait for music...';

	/// en: 'Clear cache & reload'
	String get clearCacheTooltip => 'Clear cache & reload';

	/// en: 'Settings'
	String get settingsTooltip => 'Settings';

	/// en: 'Choose lyrics'
	String get chooseLyricsTooltip => 'Choose lyrics';

	/// en: 'No lyrics found for this track'
	String get noLyricsFound => 'No lyrics found for this track';

	/// en: 'Start playing music'
	String get startPlaying => 'Start playing music';

	/// en: 'Pure Music / Instrumental'
	String get pureMusic => 'Pure Music / Instrumental';

	late final Translations$lyrics$info$en info = Translations$lyrics$info$en.internal(_root);
}

// Path: permission
class Translations$permission$en {
	Translations$permission$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Notification Access Required'
	String get title => 'Notification Access Required';

	/// en: 'Fluent Lyrics needs notification access to read media metadata from other apps.'
	String get description => 'Fluent Lyrics needs notification access to read media metadata from other apps.';

	/// en: 'GRANT ACCESS'
	String get grantAccess => 'GRANT ACCESS';

	/// en: 'Already granted? Tap to check now.'
	String get alreadyGranted => 'Already granted? Tap to check now.';
}

// Path: candidateSheet
class Translations$candidateSheet$en {
	Translations$candidateSheet$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Lyrics Picker'
	String get title => 'Lyrics Picker';

	/// en: 'Lyrics'
	String get lyricsTab => 'Lyrics';

	/// en: 'Translation'
	String get translationTab => 'Translation';

	/// en: 'Searching providers…'
	String get searchingProviders => 'Searching providers…';

	/// en: 'No candidates found'
	String get noCandidates => 'No candidates found';

	/// en: 'Refresh Lyrics'
	String get refreshLyrics => 'Refresh Lyrics';

	/// en: 'Mark as pure music'
	String get markAsPureMusic => 'Mark as pure music';

	/// en: 'Searching translations...'
	String get searchingTranslations => 'Searching translations...';

	/// en: 'No alternatives found'
	String get noAlternatives => 'No alternatives found';

	/// en: 'Refresh Translations'
	String get refreshTranslations => 'Refresh Translations';

	/// en: 'Mark as skipped'
	String get markAsSkipped => 'Mark as skipped';

	/// en: 'Instrumental'
	String get syncInstrumental => 'Instrumental';

	/// en: 'Rich Sync'
	String get syncRich => 'Rich Sync';

	/// en: 'Synced'
	String get syncSynced => 'Synced';

	/// en: 'Plain'
	String get syncPlain => 'Plain';

	/// en: '(no lyrics)'
	String get noLyricsPreview => '(no lyrics)';

	/// en: '(no preview)'
	String get noTranslationPreview => '(no preview)';

	/// en: 'Choose Rich Sync Source'
	String get chooseRichSource => 'Choose Rich Sync Source';

	/// en: '{{count}} rich lines'
	String richLines({required Object count}) => '${count} rich lines';

	/// en: 'Instrumental track'
	String get instrumentalTrack => 'Instrumental track';

	/// en: '{{count}} lines'
	String lines({required Object count}) => '${count} lines';

	/// en: 'Unknown'
	String get unknownProvider => 'Unknown';

	/// en: 'Richify'
	String get richify => 'Richify';

	/// en: 'Failed'
	String get syncFailed => 'Failed';

	/// en: 'Not usable'
	String get notUsable => 'Not usable';

	/// en: 'Skipped'
	String get skipped => 'Skipped';

	/// en: 'Offers up to {{offered}}; the current result is already {{current}}.'
	String skippedReason({required Object offered, required Object current}) => 'Offers up to ${offered}; the current result is already ${current}.';

	/// en: 'Offers up to {{offered}} and no bundled translation; the current result is already {{current}}.'
	String skippedReasonNoTranslation({required Object offered, required Object current}) => 'Offers up to ${offered} and no bundled translation; the current result is already ${current}.';

	/// en: 'Fetch'
	String get fetchSkipped => 'Fetch';

	/// en: 'Fetching…'
	String get fetchingSkipped => 'Fetching…';

	/// en: 'No lyrics found from this provider.'
	String get skippedEmpty => 'No lyrics found from this provider.';
}

// Path: settings.language
class Translations$settings$language$en {
	Translations$settings$language$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Language'
	String get title => 'Language';

	/// en: 'Choose the interface language'
	String get subtitle => 'Choose the interface language';

	/// en: 'Follow system'
	String get system => 'Follow system';
}

// Path: settings.appearance
class Translations$settings$appearance$en {
	Translations$settings$appearance$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Appearance'
	String get title => 'Appearance';

	/// en: 'Light, dark, or pure black theme'
	String get subtitle => 'Light, dark, or pure black theme';

	/// en: 'Applies to settings and about pages. The lyrics view always stays dark.'
	String get description => 'Applies to settings and about pages. The lyrics view always stays dark.';

	/// en: 'Follow system'
	String get system => 'Follow system';

	/// en: 'Light'
	String get light => 'Light';

	/// en: 'Dark'
	String get dark => 'Dark';

	/// en: 'Pure black'
	String get pureBlack => 'Pure black';

	/// en: 'Use a pure black background in dark mode, for OLED screens'
	String get pureBlackDescription => 'Use a pure black background in dark mode, for OLED screens';
}

// Path: settings.destinations
class Translations$settings$destinations$en {
	Translations$settings$destinations$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations
	late final Translations$settings$destinations$priority$en priority = Translations$settings$destinations$priority$en.internal(_root);
	late final Translations$settings$destinations$display$en display = Translations$settings$destinations$display$en.internal(_root);
	late final Translations$settings$destinations$translation$en translation = Translations$settings$destinations$translation$en.internal(_root);
	late final Translations$settings$destinations$lyricConfiguration$en lyricConfiguration = Translations$settings$destinations$lyricConfiguration$en.internal(_root);
	late final Translations$settings$destinations$cache$en cache = Translations$settings$destinations$cache$en.internal(_root);
	late final Translations$settings$destinations$misc$en misc = Translations$settings$destinations$misc$en.internal(_root);
}

// Path: settings.display
class Translations$settings$display$en {
	Translations$settings$display$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Display Configuration'
	String get sectionTitle => 'Display Configuration';

	/// en: 'Adjust how lyrics are displayed.'
	String get sectionDescription => 'Adjust how lyrics are displayed.';

	/// en: 'Font Size'
	String get fontSize => 'Font Size';

	/// en: 'Size of the lyric text in pixels.'
	String get fontSizeSubtitle => 'Size of the lyric text in pixels.';

	/// en: 'Reset to 36px'
	String get fontSizeReset => 'Reset to 36px';

	/// en: 'Inactive Line Scale'
	String get inactiveScale => 'Inactive Line Scale';

	/// en: 'Scale factor for non-highlighted lines.'
	String get inactiveScaleSubtitle => 'Scale factor for non-highlighted lines.';

	/// en: 'Reset to 85%'
	String get inactiveScaleReset => 'Reset to 85%';

	/// en: 'Blur Effect'
	String get blur => 'Blur Effect';

	/// en: 'Blur non-active lyric lines for focus.'
	String get blurSubtitle => 'Blur non-active lyric lines for focus.';

	/// en: 'Background Motion'
	String get backgroundMotion => 'Background Motion';

	/// en: 'Apply fragmented artwork with slow drifting motion to the background.'
	String get backgroundMotionSubtitle => 'Apply fragmented artwork with slow drifting motion to the background.';

	/// en: 'Lines Before Active'
	String get linesBefore => 'Lines Before Active';

	/// en: 'Number of preceding lines to show when auto-scrolling.'
	String get linesBeforeSubtitle => 'Number of preceding lines to show when auto-scrolling.';

	/// en: 'Reset to 2'
	String get linesBeforeReset => 'Reset to 2';

	/// en: 'Landscape Active Line Space'
	String get landscapeLeadingSpace => 'Landscape Active Line Space';

	/// en: 'Space kept above the active line in landscape, as a percentage of the screen height. Ignored in portrait (see Lines Before Active).'
	String get landscapeLeadingSpaceSubtitle => 'Space kept above the active line in landscape, as a percentage of the screen height. Ignored in portrait (see Lines Before Active).';

	/// en: 'Reset to 30%'
	String get landscapeLeadingSpaceReset => 'Reset to 30%';

	/// en: 'Auto-Resume Delay'
	String get autoResumeDelay => 'Auto-Resume Delay';

	/// en: 'Time to wait before auto-scrolling resumes after you manual scroll.'
	String get autoResumeDelaySubtitle => 'Time to wait before auto-scrolling resumes after you manual scroll.';

	/// en: 'Reset to 5s'
	String get autoResumeDelayReset => 'Reset to 5s';

	/// en: 'Keep Screen On'
	String get keepScreenOn => 'Keep Screen On';

	/// en: 'Prevent device from sleeping while lyrics screen is active.'
	String get keepScreenOnSubtitle => 'Prevent device from sleeping while lyrics screen is active.';

	/// en: 'Artwork Minimum Size'
	String get artworkMinSize => 'Artwork Minimum Size';

	/// en: 'Reject artwork from media sources whose shorter side is below this threshold, then try alternate sources. Set to 0 to accept any size.'
	String get artworkMinSizeSubtitle => 'Reject artwork from media sources whose shorter side is below this threshold, then try alternate sources. Set to 0 to accept any size.';

	/// en: 'Reset to 300px'
	String get artworkMinSizeReset => 'Reset to 300px';
}

// Path: settings.translation
class Translations$settings$translation$en {
	Translations$settings$translation$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Translation Configuration'
	String get sectionTitle => 'Translation Configuration';

	/// en: 'Configure translation settings.'
	String get sectionDescription => 'Configure translation settings.';

	/// en: 'Enable Translation'
	String get enable => 'Enable Translation';

	/// en: 'Show translated lyrics if available.'
	String get enableSubtitle => 'Show translated lyrics if available.';

	/// en: 'Show Translation Only When Highlighted'
	String get highlightOnly => 'Show Translation Only When Highlighted';

	/// en: 'Hide translation for non-active lines.'
	String get highlightOnlySubtitle => 'Hide translation for non-active lines.';

	/// en: 'Target Language Code'
	String get targetLanguageTitle => 'Target Language Code';

	/// en: 'Enter language codes separated by commas. The app will try to find the first available translation in the specified order. Values are case-sensitive.'
	String get targetLanguageDescription => 'Enter language codes separated by commas. The app will try to find the first available translation in the specified order. Values are case-sensitive.';

	/// en: '* Musixmatch uses "zht" for Chinese (Traditional) and "zh" for Chinese (Simplified)'
	String get targetLanguageNoteMusixmatch => '* Musixmatch uses "zht" for Chinese (Traditional) and "zh" for Chinese (Simplified)';

	/// en: '* LLM requires netural language input, use prefix "llm: [English]" to indicate the target language'
	String get targetLanguageNoteLlm => '* LLM requires netural language input, use prefix "llm: [English]" to indicate the target language';

	/// en: '* QQ Music and Netease Music only supports "zh_CN"'
	String get targetLanguageNoteCJK => '* QQ Music and Netease Music only supports "zh_CN"';

	/// en: 'e.g. en, zht, zh, jp'
	String get targetLanguageHint => 'e.g. en, zht, zh, jp';

	/// en: 'Translation Bias'
	String get bias => 'Translation Bias';

	/// en: 'Adjust timing of translation lines (ms).'
	String get biasSubtitle => 'Adjust timing of translation lines (ms).';

	/// en: 'Reset to 50ms'
	String get biasReset => 'Reset to 50ms';

	/// en: 'Alignment Similarity Threshold'
	String get alignmentThreshold => 'Alignment Similarity Threshold';

	/// en: 'Min % similarity required to pair translation with original line.'
	String get alignmentThresholdSubtitle => 'Min % similarity required to pair translation with original line.';

	/// en: 'Reset to 80%'
	String get alignmentThresholdReset => 'Reset to 80%';

	/// en: 'Cache Coverage Threshold'
	String get coverageThreshold => 'Cache Coverage Threshold';

	/// en: 'Min % of current lyric lines that must match a cached translation. Only used when source providers differ.'
	String get coverageThresholdSubtitle => 'Min % of current lyric lines that must match a cached translation. Only used when source providers differ.';

	/// en: 'Reset to 80%'
	String get coverageThresholdReset => 'Reset to 80%';

	/// en: 'LLM Configuration'
	String get llmTitle => 'LLM Configuration';

	/// en: 'OpenAI Compatible API Base URL'
	String get llmEndpointLabel => 'OpenAI Compatible API Base URL';

	/// en: 'https://api.openai.com/v1'
	String get llmEndpointHint => 'https://api.openai.com/v1';

	/// en: 'API Key'
	String get llmApiKeyLabel => 'API Key';

	/// en: 'Model Name'
	String get llmModelLabel => 'Model Name';

	/// en: 'openai/gpt-oss-120b'
	String get llmModelHint => 'openai/gpt-oss-120b';

	/// en: 'Reasoning Effort'
	String get llmReasoningTitle => 'Reasoning Effort';

	/// en: 'Set the model's reasoning effort level. Select "auto" to use default parameters without explicitly passing the reasoning field.'
	String get llmReasoningSubtitle => 'Set the model\'s reasoning effort level. Select "auto" to use default parameters without explicitly passing the reasoning field.';

	/// en: 'None'
	String get llmReasoningNone => 'None';

	/// en: 'Low'
	String get llmReasoningLow => 'Low';

	/// en: 'Medium'
	String get llmReasoningMedium => 'Medium';

	/// en: 'High'
	String get llmReasoningHigh => 'High';

	/// en: 'Auto'
	String get llmReasoningAuto => 'Auto';

	/// en: 'Time to first token'
	String get llmTtftTitle => 'Time to first token';

	/// en: 'Abort if the model produces no token within this time. Off waits indefinitely. Reasoning tokens count.'
	String get llmTtftSubtitle => 'Abort if the model produces no token within this time. Off waits indefinitely. Reasoning tokens count.';

	/// en: 'Minimum tokens per second'
	String get llmMinTpsTitle => 'Minimum tokens per second';

	/// en: 'After the first token, abort if the stream stays silent longer than 1/rate (at least 1 second). Off disables the rate limit. Non-streaming endpoints ignore this.'
	String get llmMinTpsSubtitle => 'After the first token, abort if the stream stays silent longer than 1/rate (at least 1 second). Off disables the rate limit. Non-streaming endpoints ignore this.';

	/// en: 'Off'
	String get llmLimitOff => 'Off';
}

// Path: settings.lyricConfig
class Translations$settings$lyricConfig$en {
	Translations$settings$lyricConfig$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Lyric Configuration'
	String get sectionTitle => 'Lyric Configuration';

	/// en: 'Configure how lyrics are fetched and processed.'
	String get sectionDescription => 'Configure how lyrics are fetched and processed.';

	/// en: 'Rich Sync'
	String get richSync => 'Rich Sync';

	/// en: 'Enable word-level synchronization.'
	String get richSyncSubtitle => 'Enable word-level synchronization.';

	/// en: 'Rich Sync Segment Threshold'
	String get richSyncThreshold => 'Rich Sync Segment Threshold';

	/// en: 'Word segments shorter than this are highlighted as a whole instead of animating a progress wipe. 0 animates every segment.'
	String get richSyncThresholdSubtitle => 'Word segments shorter than this are highlighted as a whole instead of animating a progress wipe. 0 animates every segment.';

	/// en: 'Reset to 800ms'
	String get richSyncThresholdReset => 'Reset to 800ms';

	/// en: 'Next Line Lead-In'
	String get lineLeadIn => 'Next Line Lead-In';

	/// en: 'Bring the next line into focus this long before it starts, so it is already sharp and bright when its first word plays. The line still switches on time, and the previous line fades out gently. 0 turns this off.'
	String get lineLeadInSubtitle => 'Bring the next line into focus this long before it starts, so it is already sharp and bright when its first word plays. The line still switches on time, and the previous line fades out gently. 0 turns this off.';

	/// en: 'Reset to 600ms'
	String get lineLeadInReset => 'Reset to 600ms';

	/// en: 'Kanji/Kana Annotation'
	String get annotation => 'Kanji/Kana Annotation';

	/// en: 'Show the reading of kanji above the line as kana, when the provider ships a reading track (romanized tracks are converted to kana).'
	String get annotationSubtitle => 'Show the reading of kanji above the line as kana, when the provider ships a reading track (romanized tracks are converted to kana).';

	/// en: 'Per-Kanji Reading Split'
	String get kanjiReadingSplit => 'Per-Kanji Reading Split';

	/// en: 'Split a compound's reading onto each kanji (勇気 → 勇ゆう, 気き) using a bundled dictionary. Only affects providers with a line-level reading track; a reading that cannot be split cleanly stays on the whole word.'
	String get kanjiReadingSplitSubtitle => 'Split a compound\'s reading onto each kanji (勇気 → 勇ゆう, 気き) using a bundled dictionary. Only affects providers with a line-level reading track; a reading that cannot be split cleanly stays on the whole word.';

	/// en: 'Annotation Pairing Bias'
	String get annotationBias => 'Annotation Pairing Bias';

	/// en: 'How far a reading line may be from a lyric line and still be paired with it (ms). Providers line their reading track up loosely, so a generous tolerance annotates more lines.'
	String get annotationBiasSubtitle => 'How far a reading line may be from a lyric line and still be paired with it (ms). Providers line their reading track up loosely, so a generous tolerance annotates more lines.';

	/// en: 'Reset to 500ms'
	String get annotationBiasReset => 'Reset to 500ms';

	/// en: 'Chinese Script Conversion'
	String get zhConversion => 'Chinese Script Conversion';

	/// en: 'Convert lyric and translation text to the selected Chinese script. Japanese text is left untouched.'
	String get zhConversionSubtitle => 'Convert lyric and translation text to the selected Chinese script. Japanese text is left untouched.';

	/// en: 'Off'
	String get zhConversionOff => 'Off';

	/// en: 'Simplified Chinese (zh_CN)'
	String get zhConversionSimplified => 'Simplified Chinese (zh_CN)';

	/// en: 'Traditional Chinese, Taiwan (zh_TW)'
	String get zhConversionTraditionalTaiwan => 'Traditional Chinese, Taiwan (zh_TW)';

	/// en: 'Traditional Chinese, Hong Kong (zh_HK)'
	String get zhConversionTraditionalHongKong => 'Traditional Chinese, Hong Kong (zh_HK)';

	/// en: 'Global Lyrics Offset'
	String get globalOffset => 'Global Lyrics Offset';

	/// en: 'Set a default offset for all lyrics (e.g. if your device has audio latency).'
	String get globalOffsetSubtitle => 'Set a default offset for all lyrics (e.g. if your device has audio latency).';

	/// en: 'Reset to 0s'
	String get globalOffsetReset => 'Reset to 0s';

	/// en: 'Trim Metadata Lines'
	String get trimTitle => 'Trim Metadata Lines';

	/// en: 'Attempt to remove staff/metadata lines from selected providers.'
	String get trimSubtitle => 'Attempt to remove staff/metadata lines from selected providers.';
}

// Path: settings.cache
class Translations$settings$cache$en {
	Translations$settings$cache$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Cache Management'
	String get sectionTitle => 'Cache Management';

	/// en: 'Manage local storage for lyrics.'
	String get sectionDescription => 'Manage local storage for lyrics.';

	/// en: 'Lyrics Cache'
	String get lyricsCacheTitle => 'Lyrics Cache';

	/// en: 'Clearing the cache will force the app to search for lyrics again.'
	String get lyricsCacheDescription => 'Clearing the cache will force the app to search for lyrics again.';

	/// en: '{{count}} items, {{size}} (Est.)'
	String lyricsCacheStats({required Object count, required Object size}) => '${count} items, ${size} (Est.)';

	/// en: 'Clear Cache'
	String get clearDialogTitle => 'Clear Cache';

	/// en: 'Are you sure you want to clear all cached lyrics?'
	String get clearDialogContent => 'Are you sure you want to clear all cached lyrics?';

	/// en: 'Cache cleared'
	String get cleared => 'Cache cleared';

	/// en: 'Clear All Lyrics Cache'
	String get clearLyricsCacheButton => 'Clear All Lyrics Cache';

	/// en: 'Artwork Cache'
	String get artworkCacheTitle => 'Artwork Cache';

	/// en: 'Clearing the cache will force the app to download artwork again.'
	String get artworkCacheDescription => 'Clearing the cache will force the app to download artwork again.';

	/// en: '{{count}} items, {{size}}'
	String artworkCacheStats({required Object count, required Object size}) => '${count} items, ${size}';

	/// en: 'Clear Artwork Cache'
	String get artworkClearDialogTitle => 'Clear Artwork Cache';

	/// en: 'Are you sure you want to clear all cached artwork?'
	String get artworkClearDialogContent => 'Are you sure you want to clear all cached artwork?';

	/// en: 'Artwork cache cleared'
	String get artworkCleared => 'Artwork cache cleared';

	/// en: 'Clear All Artwork Cache'
	String get clearArtworkCacheButton => 'Clear All Artwork Cache';

	/// en: 'Kanji Reading Dictionary'
	String get kanjiDictTitle => 'Kanji Reading Dictionary';

	/// en: 'Used by per-kanji reading split. Reload re-extracts the bundled dictionary; clear removes the extracted copy (it is restored on next use).'
	String get kanjiDictDescription => 'Used by per-kanji reading split. Reload re-extracts the bundled dictionary; clear removes the extracted copy (it is restored on next use).';

	/// en: '{{version}}, {{size}}'
	String kanjiDictStats({required Object version, required Object size}) => '${version}, ${size}';

	/// en: 'Not installed'
	String get kanjiDictMissing => 'Not installed';

	/// en: 'Reload Dictionary'
	String get kanjiDictReloadButton => 'Reload Dictionary';

	/// en: 'Clear Dictionary'
	String get kanjiDictClearButton => 'Clear Dictionary';

	/// en: 'Download Latest (EDRDG)'
	String get kanjiDictDownloadButton => 'Download Latest (EDRDG)';

	/// en: 'Dictionary reloaded'
	String get kanjiDictReloaded => 'Dictionary reloaded';

	/// en: 'Dictionary cleared'
	String get kanjiDictCleared => 'Dictionary cleared';

	/// en: 'Downloading dictionary…'
	String get kanjiDictDownloading => 'Downloading dictionary…';

	/// en: 'Dictionary updated to {{version}}'
	String kanjiDictDownloaded({required Object version}) => 'Dictionary updated to ${version}';

	/// en: 'Download failed; kept the current dictionary'
	String get kanjiDictDownloadFailed => 'Download failed; kept the current dictionary';

	/// en: 'Lyrics cache could not be opened'
	String get openFailedTitle => 'Lyrics cache could not be opened';

	/// en: '{{error}} The existing cache was left untouched. Rebuild it only if you want to discard the saved lyrics.'
	String openFailedBody({required Object error}) => '${error}\n\nThe existing cache was left untouched. Rebuild it only if you want to discard the saved lyrics.';

	/// en: 'Rebuild cache'
	String get rebuild => 'Rebuild cache';

	/// en: 'Continue without cache'
	String get continueWithout => 'Continue without cache';
}

// Path: settings.experimental
class Translations$settings$experimental$en {
	Translations$settings$experimental$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Experimental'
	String get sectionTitle => 'Experimental';

	/// en: 'Try out new features. Some may be unstable.'
	String get sectionDescription => 'Try out new features. Some may be unstable.';

	/// en: 'Rich Parts Fonts Size Glitching Fix'
	String get richInlineFix => 'Rich Parts Fonts Size Glitching Fix';

	/// en: 'Enable the font size adjustment (divide by 0.9) for rich inline lyrics. This fixes alignment issues with certain fonts, or on some devices.'
	String get richInlineFixSubtitle => 'Enable the font size adjustment (divide by 0.9) for rich inline lyrics. This fixes alignment issues with certain fonts, or on some devices.';

	/// en: 'Annotated Kanji Font Size Glitching Fix'
	String get annotationFix => 'Annotated Kanji Font Size Glitching Fix';

	/// en: 'Enable the font size adjustment (divide by 0.9) for the annotated kanji in plain lines. Use this when the ruby base prints smaller than the surrounding kana.'
	String get annotationFixSubtitle => 'Enable the font size adjustment (divide by 0.9) for the annotated kanji in plain lines. Use this when the ruby base prints smaller than the surrounding kana.';

	/// en: 'Line-Wide Rich Sync Wipe'
	String get lineWideRichWipe => 'Line-Wide Rich Sync Wipe';

	/// en: 'Sweep one soft highlight across the whole line instead of wiping each word on its own. The sweep follows each word's timing, letters rise one by one as it passes, and long held notes swell and glow.'
	String get lineWideRichWipeSubtitle => 'Sweep one soft highlight across the whole line instead of wiping each word on its own. The sweep follows each word\'s timing, letters rise one by one as it passes, and long held notes swell and glow.';

	/// en: 'Strip All Timestamps Before Render'
	String get stripTimestamps => 'Strip All Timestamps Before Render';

	/// en: 'Clear line and word timestamps before rendering so synced lyrics use the unsynced path. Cached and downloaded lyrics are left unchanged.'
	String get stripTimestampsSubtitle => 'Clear line and word timestamps before rendering so synced lyrics use the unsynced path. Cached and downloaded lyrics are left unchanged.';
}

// Path: settings.priority
class Translations$settings$priority$en {
	Translations$settings$priority$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Providers'
	String get sectionTitle => 'Providers';

	/// en: 'Reorder providers to choose where lyrics are fetched first. Drag below "DISABLED AREA" to disable. Musixmatch needs a user token.'
	String get sectionDescription => 'Reorder providers to choose where lyrics are fetched first. Drag below "DISABLED AREA" to disable. Musixmatch needs a user token.';

	/// en: 'Lyrics Cache'
	String get lyricsCacheTitle => 'Lyrics Cache';

	/// en: 'Always prioritized if enabled'
	String get lyricsCacheSubtitle => 'Always prioritized if enabled';

	/// en: 'DISABLED AREA'
	String get disabledArea => 'DISABLED AREA';

	/// en: 'Priority updated'
	String get updated => 'Priority updated';

	/// en: 'Cache enabled'
	String get cacheEnabled => 'Cache enabled';

	/// en: 'Cache disabled'
	String get cacheDisabled => 'Cache disabled';

	late final Translations$settings$priority$providers$en providers = Translations$settings$priority$providers$en.internal(_root);
	late final Translations$settings$priority$capabilities$en capabilities = Translations$settings$priority$capabilities$en.internal(_root);

	/// en: 'Open website'
	String get openWebsite => 'Open website';

	/// en: 'Musixmatch Token'
	String get musixmatchTitle => 'Musixmatch Token';

	/// en: 'Required for Musixmatch provider.'
	String get musixmatchSubtitle => 'Required for Musixmatch provider.';

	/// en: 'Enter your User Token'
	String get musixmatchHint => 'Enter your User Token';

	/// en: 'Get New Token'
	String get getNewToken => 'Get New Token';

	/// en: 'Token saved'
	String get tokenSaved => 'Token saved';

	/// en: 'New token acquired'
	String get tokenAcquired => 'New token acquired';

	/// en: 'Failed to get new token'
	String get tokenFailed => 'Failed to get new token';
}

// Path: settings.misc
class Translations$settings$misc$en {
	Translations$settings$misc$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Misc'
	String get sectionTitle => 'Misc';

	/// en: 'Miscellaneous options.'
	String get sectionDescription => 'Miscellaneous options.';

	/// en: 'System Tray Icon'
	String get tray => 'System Tray Icon';

	/// en: 'Show a Fluent Lyrics icon in the system tray with quick show/hide and quit actions. Linux uses StatusNotifierItem; GNOME may need the AppIndicator extension.'
	String get traySubtitle => 'Show a Fluent Lyrics icon in the system tray with quick show/hide and quit actions. Linux uses StatusNotifierItem; GNOME may need the AppIndicator extension.';

	/// en: 'Hide to Tray on Close'
	String get hideToTray => 'Hide to Tray on Close';

	/// en: 'When you close the main window, hide it to the tray instead of quitting. Lyrics and translations keep fetching in the background; UI rendering pauses while hidden. Use the tray menu to quit.'
	String get hideToTraySubtitle => 'When you close the main window, hide it to the tray instead of quitting. Lyrics and translations keep fetching in the background; UI rendering pauses while hidden. Use the tray menu to quit.';

	/// en: 'There is nothing here on this platform yet — system tray and lyrics streaming are only available on Linux and macOS desktops.'
	String get unsupported => 'There is nothing here on this platform yet — system tray and lyrics streaming are only available on Linux and macOS desktops.';

	/// en: 'Lyrics Stream Output'
	String get streamTitle => 'Lyrics Stream Output';

	/// en: 'Append the currently-sung lyric line to a plain text file as playback advances. The translation file mirrors the lyrics file line-for-line; lines without a translation become empty lines so external tools can index by line number. Useful for OBS, status bars, or `tail -n 1`. Leave a path empty to disable that output — the previous file (if Fluent Lyrics created it) will be removed.'
	String get streamDescription => 'Append the currently-sung lyric line to a plain text file as playback advances. The translation file mirrors the lyrics file line-for-line; lines without a translation become empty lines so external tools can index by line number. Useful for OBS, status bars, or `tail -n 1`. Leave a path empty to disable that output — the previous file (if Fluent Lyrics created it) will be removed.';

	/// en: 'Lyrics file path'
	String get lyricsPathLabel => 'Lyrics file path';

	/// en: 'Translation file path'
	String get translationPathLabel => 'Translation file path';
}

// Path: settings.appBar
class Translations$settings$appBar$en {
	Translations$settings$appBar$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Lyrics Configuration'
	String get lyricsConfiguration => 'Lyrics Configuration';
}

// Path: settings.version
class Translations$settings$version$en {
	Translations$settings$version$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Fluent Lyrics {{version}}'
	String label({required Object version}) => 'Fluent Lyrics ${version}';
}

// Path: about.contributorsPage
class Translations$about$contributorsPage$en {
	Translations$about$contributorsPage$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Unable to load contributors from GitHub'
	String get loadFailed => 'Unable to load contributors from GitHub';

	/// en: 'Try again'
	String get retry => 'Try again';

	/// en: 'No contributors found'
	String get empty => 'No contributors found';

	/// en: '{{count}} contributions'
	String contributions({required Object count}) => '${count} contributions';
}

// Path: about.providers
class Translations$about$providers$en {
	Translations$about$providers$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations
	late final Translations$about$providers$musixmatch$en musixmatch = Translations$about$providers$musixmatch$en.internal(_root);
	late final Translations$about$providers$netease$en netease = Translations$about$providers$netease$en.internal(_root);
	late final Translations$about$providers$qqmusic$en qqmusic = Translations$about$providers$qqmusic$en.internal(_root);
	late final Translations$about$providers$lrclib$en lrclib = Translations$about$providers$lrclib$en.internal(_root);
	late final Translations$about$providers$unison$en unison = Translations$about$providers$unison$en.internal(_root);
	late final Translations$about$providers$llm$en llm = Translations$about$providers$llm$en.internal(_root);
}

// Path: about.licensesPage
class Translations$about$licensesPage$en {
	Translations$about$licensesPage$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'All'
	String get all => 'All';

	/// en: 'Others'
	String get others => 'Others';

	/// en: 'Mixed'
	String get mixed => 'Mixed';

	/// en: '{{count}} entries'
	String entriesLabel({required Object count}) => '${count} entries';

	/// en: 'No license information available'
	String get empty => 'No license information available';
}

// Path: about.diagnosticsPage
class Translations$about$diagnosticsPage$en {
	Translations$about$diagnosticsPage$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Diagnostics'
	String get title => 'Diagnostics';

	/// en: 'Copy diagnostic info'
	String get copy => 'Copy diagnostic info';

	/// en: 'Diagnostic info copied'
	String get copied => 'Diagnostic info copied';

	/// en: 'Diagnostic info copied automatically'
	String get automaticCopySuccess => 'Diagnostic info copied automatically';

	/// en: 'Automatic copy failed; use the button to try again'
	String get automaticCopyFailed => 'Automatic copy failed; use the button to try again';

	/// en: 'Unable to copy diagnostic info'
	String get copyFailed => 'Unable to copy diagnostic info';

	/// en: 'Include current configuration'
	String get includeConfiguration => 'Include current configuration';

	/// en: 'Include provider order and app settings; secrets and file paths are omitted'
	String get includeConfigurationSubtitle => 'Include provider order and app settings; secrets and file paths are omitted';
}

// Path: lyrics.info
class Translations$lyrics$info$en {
	Translations$lyrics$info$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Source: {{value}}'
	String source({required Object value}) => 'Source: ${value}';

	/// en: 'Written by: {{value}}'
	String writtenBy({required Object value}) => 'Written by: ${value}';

	/// en: 'Composer: {{value}}'
	String composer({required Object value}) => 'Composer: ${value}';

	/// en: 'Contributor: {{value}}'
	String contributor({required Object value}) => 'Contributor: ${value}';

	/// en: 'Copyright: {{value}}'
	String copyright({required Object value}) => 'Copyright: ${value}';

	/// en: 'Translation Provider: {{value}}'
	String translationProvider({required Object value}) => 'Translation Provider: ${value}';

	/// en: 'Translation Contributor: {{value}}'
	String translationContributor({required Object value}) => 'Translation Contributor: ${value}';

	/// en: 'Lyrics from {{value}}'
	String lyricsFrom({required Object value}) => 'Lyrics from ${value}';

	/// en: 'submitted by {{value}}'
	String submittedBy({required Object value}) => 'submitted by ${value}';
}

// Path: settings.destinations.priority
class Translations$settings$destinations$priority$en {
	Translations$settings$destinations$priority$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Providers'
	String get title => 'Providers';

	/// en: 'Order, enable/disable, Musixmatch token'
	String get subtitle => 'Order, enable/disable, Musixmatch token';
}

// Path: settings.destinations.display
class Translations$settings$destinations$display$en {
	Translations$settings$destinations$display$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Display'
	String get title => 'Display';

	/// en: 'Font size, blur, background motion, scroll behavior'
	String get subtitle => 'Font size, blur, background motion, scroll behavior';
}

// Path: settings.destinations.translation
class Translations$settings$destinations$translation$en {
	Translations$settings$destinations$translation$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Translation'
	String get title => 'Translation';

	/// en: 'Translation targets, LLM config, alignment'
	String get subtitle => 'Translation targets, LLM config, alignment';
}

// Path: settings.destinations.lyricConfiguration
class Translations$settings$destinations$lyricConfiguration$en {
	Translations$settings$destinations$lyricConfiguration$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Lyric Configuration'
	String get title => 'Lyric Configuration';

	/// en: 'Rich sync, offset, metadata trim'
	String get subtitle => 'Rich sync, offset, metadata trim';
}

// Path: settings.destinations.cache
class Translations$settings$destinations$cache$en {
	Translations$settings$destinations$cache$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Cache Management'
	String get title => 'Cache Management';

	/// en: 'Clear lyrics and artwork cache'
	String get subtitle => 'Clear lyrics and artwork cache';
}

// Path: settings.destinations.misc
class Translations$settings$destinations$misc$en {
	Translations$settings$destinations$misc$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Misc'
	String get title => 'Misc';

	/// en: 'System tray and other miscellaneous options'
	String get subtitle => 'System tray and other miscellaneous options';
}

// Path: settings.priority.providers
class Translations$settings$priority$providers$en {
	Translations$settings$priority$providers$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'LRCLIB'
	String get lrclibName => 'LRCLIB';

	/// en: 'Musixmatch'
	String get musixmatchName => 'Musixmatch';

	/// en: 'Netease Music'
	String get neteaseName => 'Netease Music';

	/// en: 'QQ Music'
	String get qqmusicName => 'QQ Music';

	/// en: 'Kugou Music'
	String get kugouName => 'Kugou Music';

	/// en: 'YouTube Music'
	String get youtubeMusicName => 'YouTube Music';

	/// en: 'Unison'
	String get unisonName => 'Unison';

	/// en: 'LLM Translation'
	String get llmName => 'LLM Translation';

	/// en: 'Cache'
	String get cacheName => 'Cache';
}

// Path: settings.priority.capabilities
class Translations$settings$priority$capabilities$en {
	Translations$settings$priority$capabilities$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Plain'
	String get plain => 'Plain';

	/// en: 'Synced'
	String get line => 'Synced';

	/// en: 'Rich Sync'
	String get inline => 'Rich Sync';

	/// en: 'Translation'
	String get translation => 'Translation';

	/// en: 'Kana'
	String get kana => 'Kana';

	/// en: 'Romaji'
	String get romaji => 'Romaji';

	/// en: 'Cached results'
	String get cached => 'Cached results';
}

// Path: about.providers.musixmatch
class Translations$about$providers$musixmatch$en {
	Translations$about$providers$musixmatch$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Musixmatch'
	String get name => 'Musixmatch';

	/// en: 'Lyrics catalog and translation data'
	String get description => 'Lyrics catalog and translation data';
}

// Path: about.providers.netease
class Translations$about$providers$netease$en {
	Translations$about$providers$netease$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Netease Music'
	String get name => 'Netease Music';

	/// en: 'Lyrics and translation data from Netease Music'
	String get description => 'Lyrics and translation data from Netease Music';
}

// Path: about.providers.qqmusic
class Translations$about$providers$qqmusic$en {
	Translations$about$providers$qqmusic$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'QQ Music'
	String get name => 'QQ Music';

	/// en: 'Lyrics and translation data from QQ Music'
	String get description => 'Lyrics and translation data from QQ Music';
}

// Path: about.providers.lrclib
class Translations$about$providers$lrclib$en {
	Translations$about$providers$lrclib$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'LRCLIB'
	String get name => 'LRCLIB';

	/// en: 'Open lyrics database'
	String get description => 'Open lyrics database';
}

// Path: about.providers.unison
class Translations$about$providers$unison$en {
	Translations$about$providers$unison$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Unison'
	String get name => 'Unison';

	/// en: 'Community-submitted lyrics database'
	String get description => 'Community-submitted lyrics database';
}

// Path: about.providers.llm
class Translations$about$providers$llm$en {
	Translations$about$providers$llm$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'LLM Translation'
	String get name => 'LLM Translation';

	/// en: 'Optional translation through an OpenAI-compatible API'
	String get description => 'Optional translation through an OpenAI-compatible API';
}
