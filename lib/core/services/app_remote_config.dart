/// v1.6: app settings (besides the ads) that can be changed from Firebase
/// Remote Config without a new APK. Read with [AppRemoteConfig.string];
/// until Firebase answers (or when it is not set up) the defaults apply.
///
/// | Key                 | Default |
/// |---------------------|---------|
/// | groq_api_url        | https://api.groq.com/openai/v1/chat/completions |
/// | groq_api_key        | (empty: the key built into the app is used)     |
/// | groq_model          | openai/gpt-oss-120b                             |
/// | privacy_policy_url  | docs/PRIVACY_POLICY.md on GitHub                |
/// | terms_url           | docs/TERMS.md on GitHub                         |
/// | app_download_url    | the GitHub releases page                        |
/// | contact_email       | muhammadalamrush044@gmail.com                   |
class AppRemoteConfig {
  AppRemoteConfig._();

  static const String kGroqApiUrl = 'groq_api_url';
  static const String kGroqApiKey = 'groq_api_key';
  static const String kGroqModel = 'groq_model';
  static const String kPrivacyUrl = 'privacy_policy_url';
  static const String kTermsUrl = 'terms_url';
  static const String kDownloadUrl = 'app_download_url';
  static const String kContactEmail = 'contact_email';

  static const Map<String, String> defaults = {
    kGroqApiUrl: 'https://api.groq.com/openai/v1/chat/completions',
    kGroqApiKey: '',
    kGroqModel: 'openai/gpt-oss-120b',
    kPrivacyUrl: 'https://github.com/Muhammad-Alam12/holy-quran/blob/main/docs/PRIVACY_POLICY.md',
    kTermsUrl:
        'https://github.com/Muhammad-Alam12/holy-quran/blob/main/docs/TERMS.md',
    kDownloadUrl: 'https://github.com/Muhammad-Alam12/holy-quran/releases',
    kContactEmail: 'muhammadalamrush044@gmail.com',
  };

  static final Map<String, String> _values = {};

  /// Called by the Remote Config loader with its string reader.
  static void update(String Function(String key) getString) {
    for (final k in defaults.keys) {
      _values[k] = getString(k).trim();
    }
  }

  /// The remote value, or the default when the remote one is empty.
  static String string(String key) {
    final v = _values[key];
    return (v == null || v.isEmpty) ? (defaults[key] ?? '') : v;
  }

  /// An https URL from Remote Config, else the default.
  static String url(String key) {
    final v = string(key);
    return v.startsWith('https://') ? v : (defaults[key] ?? '');
  }

  /// Test hook.
  static void reset() => _values.clear();
}
