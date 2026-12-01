import 'package:fluent_lyrics/services/media_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('cc.koto.fluent_lyrics/media');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          return call.method == 'seek' ? true : null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('a seek notifies with the target, not the pre-seek position', () async {
    final service = AndroidMediaService();
    final seen = <Duration>[];
    service.addListener(() => seen.add(service.status.position));

    await service.seek(const Duration(seconds: 42));

    // Listeners re-read status on the hold notification. A stale pre-seek
    // position there pulls the current lyric line back for a frame.
    expect(seen, isNotEmpty);
    expect(seen.first, const Duration(seconds: 42));
    service.dispose();
  });
}
