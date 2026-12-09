import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/services/app_remote_config.dart';

void main() {
  tearDown(AppRemoteConfig.reset);

  test('defaults until Remote Config answers', () {
    expect(
      AppRemoteConfig.url(AppRemoteConfig.kGroqApiUrl),
      'https://api.groq.com/openai/v1/chat/completions',
    );
    expect(AppRemoteConfig.string(AppRemoteConfig.kGroqApiKey), isEmpty);
    expect(AppRemoteConfig.url(AppRemoteConfig.kTermsUrl), contains('TERMS'));
  });

  test('remote values win; empty or non-https fall back', () {
    AppRemoteConfig.update(
      (k) =>
          {
            AppRemoteConfig.kGroqModel: 'llama-3.3-70b-versatile',
            AppRemoteConfig.kPrivacyUrl: 'http://insecure.example',
            AppRemoteConfig.kTermsUrl: 'https://example.com/terms',
          }[k] ??
          '',
    );
    expect(
      AppRemoteConfig.string(AppRemoteConfig.kGroqModel),
      'llama-3.3-70b-versatile',
    );
    expect(
      AppRemoteConfig.url(AppRemoteConfig.kPrivacyUrl),
      AppRemoteConfig.defaults[AppRemoteConfig.kPrivacyUrl],
    );
    expect(
      AppRemoteConfig.url(AppRemoteConfig.kTermsUrl),
      'https://example.com/terms',
    );
  });
}
