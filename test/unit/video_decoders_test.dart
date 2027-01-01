import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/watch/video_decoders.dart';

void main() {
  test('the card that draws also decodes', () {
    String first(Map<String, String> env) => videoDecoders('linux', env).first;
    expect(first(const {}), 'VAAPI');
    expect(first(const {'__GLX_VENDOR_LIBRARY_NAME': 'mesa'}), 'VAAPI');
    expect(first(const {'__GLX_VENDOR_LIBRARY_NAME': 'nvidia'}), 'NVDEC');
  });

  test('the processor is the last resort everywhere', () {
    for (final system in ['android', 'windows', 'linux', 'macos', 'ios']) {
      expect(videoDecoders(system, const {}).last, 'FFmpeg');
    }
  });
}
