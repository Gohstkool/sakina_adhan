import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakina_adhan/models/release_info.dart';
import 'package:sakina_adhan/services/update_service.dart';

void main() {
  group('ReleaseInfo & UpdateService', () {
    test('compares semantic versions accurately', () {
      expect(ReleaseInfo.isNewerVersion('1.0.0', 'v1.0.1'), isTrue);
      expect(ReleaseInfo.isNewerVersion('1.0.0', '1.2.0'), isTrue);
      expect(ReleaseInfo.isNewerVersion('1.2.0', 'v1.2.0'), isFalse);
      expect(ReleaseInfo.isNewerVersion('1.2.1', '1.2.0'), isFalse);
      expect(ReleaseInfo.isNewerVersion('1.0.0+1', 'v1.0.0+5'), isFalse);
    });

    test('detects newer GitHub Release and picks platform-specific asset',
        () async {
      final mockClient = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://api.github.com/repos/octo/sakina_adhan/releases/latest',
        );
        return http.Response(
          jsonEncode({
            'tag_name': 'v1.3.0',
            'name': 'سكينة v1.3.0',
            'body': 'إضافة تحسينات جديدة',
            'html_url': 'https://github.com/octo/sakina_adhan/releases/tag/v1.3.0',
            'published_at': '2026-12-08T10:00:00Z',
            'assets': [
              {
                'name': 'sakina-android.apk',
                'browser_download_url':
                    'https://github.com/octo/sakina_adhan/releases/download/v1.3.0/sakina-android.apk',
                'size': 15728640,
              },
              {
                'name': 'sakina-windows.zip',
                'browser_download_url':
                    'https://github.com/octo/sakina_adhan/releases/download/v1.3.0/sakina-windows.zip',
                'size': 12582912,
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UpdateService(client: mockClient);
      final androidResult = await service.checkLatestRelease(
        owner: 'octo',
        repo: 'sakina_adhan',
        currentVersion: '1.0.0',
        platformKeyOverride: 'android',
      );

      expect(androidResult.status, UpdateCheckStatus.updateAvailable);
      expect(androidResult.release?.version, '1.3.0');
      expect(androidResult.platformAsset?.name, 'sakina-android.apk');

      final windowsResult = await service.checkLatestRelease(
        owner: 'octo',
        repo: 'sakina_adhan',
        currentVersion: '1.3.0',
        platformKeyOverride: 'windows',
      );
      expect(windowsResult.status, UpdateCheckStatus.upToDate);
      expect(windowsResult.platformAsset?.name, 'sakina-windows.zip');
    });

    test('returns notConfigured when placeholder repo owner is unchanged',
        () async {
      final service = UpdateService();
      final result = await service.checkLatestRelease(
        owner: 'YOUR_GITHUB_USERNAME',
        repo: 'sakina_adhan',
      );
      expect(result.status, UpdateCheckStatus.notConfigured);
    });
  });
}
