import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../i18n/strings.g.dart';
import '../../theme/monospace_text_style.dart';
import '../../theme/settings_colors.dart';
import '../../utils/spdx_license_detector.dart';
import '../../widgets/settings_scaffold.dart';

/// Bucket key for packages whose license cannot be identified at all.
const String _othersKey = '\u0000others';

/// Bucket key for packages that mix more than one distinct detected license.
const String _mixedKey = '\u0000mixed';

/// Open-source licenses page.
///
/// Replaces Flutter's built-in [showLicensePage] with a page that follows the
/// settings/about design language. Packages are tagged by their SPDX license
/// identifier (or "Others" when a single id cannot be resolved) and can be
/// filtered by tag for a quick overview.
class AboutLicensesScreen extends StatefulWidget {
  /// License source. Defaults to [LicenseRegistry.licenses]; tests inject a
  /// fake stream through this.
  final Stream<LicenseEntry> Function()? licenses;

  const AboutLicensesScreen({super.key, this.licenses});

  @override
  State<AboutLicensesScreen> createState() => _AboutLicensesScreenState();
}

class _AboutLicensesScreenState extends State<AboutLicensesScreen> {
  late final Future<_LicenseData> _future;
  String? _selectedBucket;

  @override
  void initState() {
    super.initState();
    _future = _aggregate((widget.licenses ?? () => LicenseRegistry.licenses)());
  }

  Future<_LicenseData> _aggregate(Stream<LicenseEntry> source) async {
    final entriesByPackage = <String, List<LicenseEntry>>{};
    await for (final entry in source) {
      for (final package in entry.packages) {
        entriesByPackage.putIfAbsent(package, () => []).add(entry);
      }
    }

    final packages = <_PackageLicense>[];
    for (final MapEntry(key: name, value: entries)
        in entriesByPackage.entries) {
      final detected = <String>{};
      for (final entry in entries) {
        final id = detectSpdxLicense(_entryText(entry));
        if (id != null) detected.add(id);
      }
      // A package often ships extra entries that carry no license signature:
      // an Apache NOTICE file, a bare copyright line. Those resolve to null
      // and are ignored here. One distinct id tags the package with it; two or
      // more distinct ids mean a mix, so it gets a "Mixed" tag *and* a tag for
      // each identified license (and joins each of those buckets); nothing
      // identified at all falls under "Others".
      final List<String> tags;
      if (detected.length == 1) {
        tags = [detected.first];
      } else if (detected.length >= 2) {
        tags = [_mixedKey, ...detected.toList()..sort()];
      } else {
        tags = const [_othersKey];
      }
      packages.add(_PackageLicense(name: name, tags: tags, entries: entries));
    }

    packages.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );

    // A package is counted in every bucket it carries a tag for, so a Mixed
    // package also adds to each of its licenses' counts.
    final counts = <String, int>{};
    for (final package in packages) {
      for (final tag in package.tags) {
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }

    final buckets = counts.keys.toList()
      ..sort((a, b) {
        // "Others" always sinks to the very end and "Mixed" just above it;
        // the identified licenses rank by frequency, then alphabetically so
        // the order is stable.
        int rank(String key) =>
            key == _othersKey ? 2 : (key == _mixedKey ? 1 : 0);
        final byRank = rank(a).compareTo(rank(b));
        if (byRank != 0) return byRank;
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });

    return _LicenseData(packages: packages, buckets: buckets, counts: counts);
  }

  static String _entryText(LicenseEntry entry) {
    return entry.paragraphs.map((paragraph) => paragraph.text).join('\n');
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: t.about.openSourceLicenses,
      child: FutureBuilder<_LicenseData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data;
          if (data == null || data.packages.isEmpty) {
            return _EmptyMessage(message: t.about.licensesPage.empty);
          }
          return _buildContent(context, data);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, _LicenseData data) {
    final selected = _selectedBucket;
    final visible = selected == null
        ? data.packages
        : data.packages.where((p) => p.tags.contains(selected)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FilterBar(
          data: data,
          selected: selected,
          onSelected: (bucket) => setState(() => _selectedBucket = bucket),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 2, 24, 16),
          child: Text(
            t.about.licensesPage.entriesLabel(count: visible.length),
            style: TextStyle(
              color: context.settingsColors.fg(0.4),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListView.separated(
              itemCount: visible.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final package = visible[index];
                return _PackageRow(
                  package: package,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => _LicenseDetailScreen(package: package),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Horizontally scrolling row of license filter tags.
class _FilterBar extends StatefulWidget {
  final _LicenseData data;
  final String? selected;
  final ValueChanged<String?> onSelected;

  const _FilterBar({
    required this.data,
    required this.selected,
    required this.onSelected,
  });

  @override
  State<_FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends State<_FilterBar> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // A horizontal scroll view ignores the (vertical) mouse wheel on desktop, so
  // translate wheel deltas into horizontal offset here.
  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || !_controller.hasClients) return;
    final delta = event.scrollDelta.dy;
    if (delta == 0) return;
    final position = _controller.position;
    final target = (_controller.offset + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target != _controller.offset) _controller.jumpTo(target);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final selected = widget.selected;
    return Listener(
      onPointerSignal: _onPointerSignal,
      child: ScrollConfiguration(
        // Also allow click-and-drag scrolling with a mouse/trackpad.
        behavior: ScrollConfiguration.of(context).copyWith(
          scrollbars: false,
          dragDevices: const {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
            PointerDeviceKind.stylus,
          },
        ),
        child: SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
          child: Row(
            children: [
              _FilterChip(
                label: t.about.licensesPage.all,
                count: data.packages.length,
                color: _allColor,
                selected: selected == null,
                onTap: () => widget.onSelected(null),
              ),
              for (final bucket in data.buckets) ...[
                const SizedBox(width: 8),
                _FilterChip(
                  label: _bucketLabel(bucket),
                  count: data.counts[bucket] ?? 0,
                  color: _bucketColor(bucket),
                  selected: selected == bucket,
                  onTap: () => widget.onSelected(bucket),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.count,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.settingsColors;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.18) : colors.fg(0.045),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? color.withValues(alpha: 0.55) : colors.fg(0.06),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected ? colors.onSurface : colors.fg(0.68),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: TextStyle(
                  color: selected ? color : colors.fg(0.4),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PackageRow extends StatelessWidget {
  final _PackageLicense package;
  final VoidCallback onTap;

  const _PackageRow({required this.package, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.settingsColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.fg(0.045),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.fg(0.05)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        package.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.fg(0.9),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final tag in package.tags)
                            _LicenseTag(bucket: tag),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: colors.fg(0.3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small SPDX tag chip, matching the capability-tag style used elsewhere.
class _LicenseTag extends StatelessWidget {
  final String bucket;

  const _LicenseTag({required this.bucket});

  @override
  Widget build(BuildContext context) {
    final color = _bucketColor(bucket);
    final label = _bucketLabel(bucket);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: context.settingsColors.fg(0.72),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _LicenseDetailScreen extends StatelessWidget {
  final _PackageLicense package;

  const _LicenseDetailScreen({required this.package});

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: package.name,
      child: Container(
        margin: const EdgeInsets.fromLTRB(24, 8, 24, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListView.separated(
          itemBuilder: (context, index) {
            if (index == package.entries.length) {
              return const SizedBox(height: 8);
            }
            final entry = package.entries[index];
            return _LicenseEntryBlock(entry: entry);
          },
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemCount: package.entries.length + 1,
        ),
      ),
    );
  }
}

/// A single license entry rendered as an editor-style tab: the detected
/// license id sits in a tab with rounded top corners and a colored top accent,
/// attached to the license-text card below it.
class _LicenseEntryBlock extends StatelessWidget {
  final LicenseEntry entry;

  const _LicenseEntryBlock({required this.entry});

  @override
  Widget build(BuildContext context) {
    final colors = context.settingsColors;
    final text = _AboutLicensesScreenState._entryText(entry);
    final bucket = detectSpdxLicense(text) ?? _othersKey;
    final color = _bucketColor(bucket).withAlpha(128);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tab: rounded top corners, flat bottom, a thin colored accent line
        // along the very top edge.
        Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          decoration: BoxDecoration(
            color: colors.fg(0.08),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border: Border(
              top: BorderSide(color: color, width: 1),
              right: BorderSide(color: color, width: 1),
              left: BorderSide(color: color, width: 1),
            ),
          ),
          child: Text(
            _bucketLabel(bucket),
            style: TextStyle(
              color: colors.fg(0.88),
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ),
        // Body: square top-left corner where the tab attaches, rounded
        // elsewhere, so the tab reads as part of the same surface.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.fg(0.045),
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(12),
              bottomLeft: Radius.circular(12),
              bottomRight: Radius.circular(12),
            ),
            border: Border.all(color: color, width: 1),
          ),
          child: SelectableText(
            text,
            style: monospaceTextStyle(
              color: colors.fg(0.82),
              fontSize: 12,
              height: 1.55,
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  final String message;

  const _EmptyMessage({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = context.settingsColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.description_outlined, size: 42, color: colors.fg(0.45)),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.fg(0.65),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Human label for a bucket: the SPDX id, or the localized "Mixed"/"Others".
String _bucketLabel(String bucket) {
  if (bucket == _othersKey) return t.about.licensesPage.others;
  if (bucket == _mixedKey) return t.about.licensesPage.mixed;
  return bucket;
}

const Color _allColor = Color(0xFF4F8CFF);
const Color _mixedColor = Color(0xFF9B8AC4);
const Color _othersColor = Color(0xFF9AA0A6);

/// Muted, family-grouped colors so licenses can be told apart at a glance.
/// Copyleft (GPL/LGPL/AGPL) shares red; BSD variants share teal; public-domain
/// dedications share gray.
Color _bucketColor(String bucket) {
  if (bucket == _othersKey) return _othersColor;
  if (bucket == _mixedKey) return _mixedColor;
  switch (bucket) {
    case 'MIT':
      return const Color(0xFF4F8CFF);
    case 'Apache-2.0':
      return const Color(0xFFF2994A);
    case 'BSD-2-Clause':
    case 'BSD-3-Clause':
    case 'BSD-2/3-Clause':
    case '0BSD':
      return const Color(0xFF26A69A);
    case 'MPL-2.0':
      return const Color(0xFF66BB6A);
    case 'ISC':
      return const Color(0xFF7E8CE0);
    case 'Zlib':
      return const Color(0xFFAB7DF0);
    case 'BSL-1.0':
      return const Color(0xFF8D6E63);
    case 'Unlicense':
    case 'CC0-1.0':
    case 'WTFPL':
      return const Color(0xFF9AA0A6);
  }
  if (bucket.startsWith('GPL-') ||
      bucket.startsWith('LGPL-') ||
      bucket.startsWith('AGPL-')) {
    return const Color(0xFFEF5350);
  }
  return _othersColor;
}

@immutable
class _LicenseData {
  final List<_PackageLicense> packages;
  final List<String> buckets;
  final Map<String, int> counts;

  const _LicenseData({
    required this.packages,
    required this.buckets,
    required this.counts,
  });
}

@immutable
class _PackageLicense {
  final String name;

  /// Ordered tags / bucket keys this package belongs to. A single detected
  /// license is `[id]`; a mix is `[_mixedKey, ...ids]`; nothing identified is
  /// `[_othersKey]`. The package appears under every bucket listed here.
  final List<String> tags;
  final List<LicenseEntry> entries;

  const _PackageLicense({
    required this.name,
    required this.tags,
    required this.entries,
  });
}
