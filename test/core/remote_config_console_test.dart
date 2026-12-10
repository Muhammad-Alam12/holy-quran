import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';

void main() {
  const userJson = '{"all":1,"allads":1,"banner":1,"home_banner":1,'
      '"splash_inter":0,"surah_reader_banner":0,"interstitial_interval":3}';

  test('ads JSON parameter is read', () {
    final m = RemoteConfigService.mergeConsole('', {'ads': userJson});
    expect(m['splash_inter'], 0);
    expect(m['home_banner'], 1);
  });

  test('JSON under another parameter name is read', () {
    final m = RemoteConfigService.mergeConsole(
        jsonEncode({'home_banner': 1}), {'tawalla_ads': '{"home_banner":0}'});
    expect(m['home_banner'], 0);
  });

  test('one parameter per key is read', () {
    final m = RemoteConfigService.mergeConsole(
        jsonEncode({'home_banner': 1, 'all': 1}),
        {'home_banner': '0', 'all': '0'});
    expect(m['home_banner'], '0');
    expect(m['all'], '0');
  });

  test('switches follow console values', () {
    final s = RemoteConfigService()
      ..debugSetConsole({'ads': userJson.replaceFirst('"home_banner":1', '"home_banner":0')});
    expect(s.switchOn('home_banner'), isFalse);
    expect(s.switchOn('banner'), isTrue);
    s.debugSetConsole({'allads': '0'});
    expect(s.adsMasterOn, isFalse);
  });

  test('existing console parameters are read', () {
    final s = RemoteConfigService()
      ..debugSetConsole({
        'admob_interstitial_unit_id': 'ca-app-pub-1/2',
        'ads_enabled': '0',
      });
    expect(s.getString('ad_unit_inter'), 'ca-app-pub-1/2');
    expect(s.adsMasterOn, isFalse);
  });
}
