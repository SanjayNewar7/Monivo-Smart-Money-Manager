import 'package:bluewallet_np/services/gemini_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Personal dates do not require web sources, external rates do', () {
    expect(GeminiService.needsCurrentWebInformation('What did I spend today?'),
        isFalse);
    expect(
        GeminiService.needsCurrentWebInformation('What is the current exchange rate?'),
        isTrue);
  });
}
