/// Heuristic SPDX license identification for the licenses page.
///
/// Flutter's [LicenseRegistry] only exposes raw license text, never an SPDX
/// identifier. This maps the common license bodies shipped by pub packages
/// and the Flutter engine to a single SPDX id so the page can tag each
/// package. Anything we cannot confidently match stays `null`, and the UI
/// buckets it under "Others".
library;

/// Detects the SPDX identifier for a single license [text].
///
/// Returns a canonical SPDX id (for example `MIT`, `BSD-3-Clause`,
/// `Apache-2.0`) or `null` when the text does not match a known license.
/// Matching is signature-based: it looks for the few phrases that uniquely
/// identify each family, so re-wrapped or re-indented text still resolves.
String? detectSpdxLicense(String text) {
  final n = _normalize(text);
  if (n.isEmpty) return null;

  // Public-domain dedications first: their wording is unmistakable and would
  // otherwise be mistaken for a permissive license.
  if (n.contains(
    'this is free and unencumbered software released into the public domain',
  )) {
    return 'Unlicense';
  }
  if (n.contains('creative commons') &&
      (n.contains('cc0') || n.contains('public domain dedication'))) {
    return 'CC0-1.0';
  }
  if (n.contains('do what the fuck you want to public license')) {
    return 'WTFPL';
  }

  // GNU family. Check Affero/Lesser before the plain GPL phrase, because both
  // contain "general public license".
  if (n.contains('general public license')) {
    if (n.contains('affero')) return _gnuVersion(n, 'AGPL', fallback: '3.0');
    if (n.contains('lesser') || n.contains('library general public license')) {
      return _gnuVersion(n, 'LGPL', fallback: '3.0');
    }
    return _gnuVersion(n, 'GPL', fallback: '3.0');
  }

  if (n.contains('apache license') && n.contains('version 2.0')) {
    return 'Apache-2.0';
  }
  if (n.contains('mozilla public license')) {
    return 'MPL-2.0';
  }
  if (n.contains('boost software license')) {
    return 'BSL-1.0';
  }

  // zlib has a distinctive clause the BSD texts lack, so match it first.
  if (n.contains('altered source versions must be plainly marked')) {
    return 'Zlib';
  }

  // BSD family: the shared preamble, then the 3rd "neither the name" clause
  // tells 3-clause from 2-clause.
  if (n.contains('redistribution and use in source and binary forms')) {
    if (n.contains('neither the name')) return 'BSD-3-Clause';
    return 'BSD-2-Clause';
  }

  // Short reference notices that name a license without quoting its body.
  // Dart, Flutter, and Google packages ship a one-line "BSD-style license"
  // notice instead of the full text; in that ecosystem it is BSD-3-Clause.
  if (n.contains('bsd-style license') || n.contains('bsd style license')) {
    return 'BSD-2/3-Clause';
  }

  if (n.contains(
    'permission to use, copy, modify, and/or distribute this software for any purpose',
  )) {
    return 'ISC';
  }

  // MIT / Expat. The grant line is enough; the "as is" paragraph may use
  // straight or curly quotes, so we do not require it.
  if (n.contains('permission is hereby granted, free of charge')) {
    return 'MIT';
  }

  return null;
}

String _gnuVersion(String n, String family, {required String fallback}) {
  if (n.contains('version 3')) return '$family-3.0';
  if (family == 'LGPL' && n.contains('version 2.1')) return 'LGPL-2.1';
  if (n.contains('version 2')) return '$family-2.0';
  return '$family-$fallback';
}

/// Lowercases and collapses all whitespace runs to single spaces so that
/// line-wrapped or re-indented license text matches the signature phrases.
String _normalize(String text) {
  return text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
}
