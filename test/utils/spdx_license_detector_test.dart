import 'package:flutter_test/flutter_test.dart';
import 'package:fluent_lyrics/utils/spdx_license_detector.dart';

void main() {
  group('detectSpdxLicense', () {
    test('MIT by grant line', () {
      const text =
          'MIT License\n\nCopyright (c) 2020 Example\n\nPermission is hereby '
          'granted, free of charge, to any person obtaining a copy of this '
          'software and associated documentation files (the "Software"), to '
          'deal in the Software without restriction.';
      expect(detectSpdxLicense(text), 'MIT');
    });

    test('Apache-2.0', () {
      const text =
          'Apache License\nVersion 2.0, January 2004\n'
          'http://www.apache.org/licenses/';
      expect(detectSpdxLicense(text), 'Apache-2.0');
    });

    test('BSD-3-Clause when the "neither the name" clause is present', () {
      const text =
          'Redistribution and use in source and binary forms, with or without '
          'modification, are permitted provided that the following conditions '
          'are met:\n* Neither the name of the copyright holder may be used to '
          'endorse or promote products.';
      expect(detectSpdxLicense(text), 'BSD-3-Clause');
    });

    test('BSD-2-Clause when the third clause is absent', () {
      const text =
          'Redistribution and use in source and binary forms, with or without '
          'modification, are permitted provided that the following conditions '
          'are met.';
      expect(detectSpdxLicense(text), 'BSD-2-Clause');
    });

    test('ISC', () {
      const text =
          'Permission to use, copy, modify, and/or distribute this software '
          'for any purpose with or without fee is hereby granted.';
      expect(detectSpdxLicense(text), 'ISC');
    });

    test('zlib is matched before the BSD preamble check', () {
      const text =
          'Redistribution and use in source and binary forms. '
          '2. Altered source versions must be plainly marked as such.';
      expect(detectSpdxLicense(text), 'Zlib');
    });

    test('MPL-2.0', () {
      expect(
        detectSpdxLicense('Mozilla Public License Version 2.0'),
        'MPL-2.0',
      );
    });

    test('GNU family resolves Affero/Lesser/plain and version', () {
      expect(
        detectSpdxLicense('GNU AFFERO GENERAL PUBLIC LICENSE\nVersion 3'),
        'AGPL-3.0',
      );
      expect(
        detectSpdxLicense('GNU LESSER GENERAL PUBLIC LICENSE\nVersion 2.1'),
        'LGPL-2.1',
      );
      expect(
        detectSpdxLicense('GNU GENERAL PUBLIC LICENSE\nVersion 2, June 1991'),
        'GPL-2.0',
      );
    });

    test('public-domain dedications', () {
      expect(
        detectSpdxLicense(
          'This is free and unencumbered software released into the public '
          'domain.',
        ),
        'Unlicense',
      );
    });

    test('BSD-style reference notice resolves to a BSD tag', () {
      const text =
          'Copyright 2013 The Flutter Authors. All rights reserved. Use of '
          'this source code is governed by a BSD-style license that can be '
          'found in the LICENSE file.';
      expect(detectSpdxLicense(text), 'BSD-2/3-Clause');
    });

    test('re-wrapped and re-indented text still matches', () {
      const text =
          '   Permission   is hereby\n   granted, free of charge\n'
          '   to any person.';
      expect(detectSpdxLicense(text), 'MIT');
    });

    test('unknown or empty text returns null', () {
      expect(detectSpdxLicense('All rights reserved. Proprietary.'), isNull);
      expect(detectSpdxLicense('   '), isNull);
      expect(detectSpdxLicense(''), isNull);
    });
  });
}
