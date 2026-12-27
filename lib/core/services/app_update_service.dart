import 'dart:convert';
import 'dart:io';

import '../../app/constants/app_constants.dart';

class AppRelease {
  final String version;
  final String releaseMarkdown;
  final String whatsNewMarkdown;
  final Map<String, String> downloads;
  final Map<String, String> checksums;
  final String minimumAppVersion;

  const AppRelease({
    required this.version,
    required this.releaseMarkdown,
    required this.whatsNewMarkdown,
    required this.downloads,
    required this.checksums,
    required this.minimumAppVersion,
  });
}

class AppUpdateService {
  static const String _apiRoot =
      'https://api.github.com/repos/kutlwano-drew/linux_gui_project/contents/app_updates/file_peek';

  Future<AppRelease?> checkForUpdate() async {
    final client = HttpClient()..userAgent = 'FilePeek/${AppConstants.appVersion}';
    try {
      final entries = await _getJson(client, Uri.parse(_apiRoot)) as List<dynamic>;
      final versions = entries
          .whereType<Map<String, dynamic>>()
          .where((e) => e['type'] == 'dir' && _version(e['name']?.toString()) != null)
          .map((e) => e['name'].toString())
          .toList()
        ..sort(_compareVersions);
      final newer = versions.where((v) => _compareVersions(v, AppConstants.appVersion) > 0).toList();
      if (newer.isEmpty) return null;
      final latest = newer.last;
      if (_compareVersions(latest, AppConstants.appVersion) <= 0) return null;
      final files = await _getJson(client, Uri.parse('$_apiRoot/$latest')) as List<dynamic>;
      final fileMap = <String, String>{};
      for (final item in files.whereType<Map<String, dynamic>>()) {
        if (item['name'] != null && item['download_url'] != null) {
          fileMap[item['name'].toString().toLowerCase()] = item['download_url'].toString();
        }
      }
      final release = await _readRemote(client, fileMap['release.md']);
      final whatsNew = await _readRemote(client,
          fileMap['whats_new.md'] ?? fileMap['whatsnew.md'] ?? fileMap['what_new.md']);
      final downloadsText = await _readRemote(client, fileMap['downloads.md']);
      return AppRelease(
        version: latest,
        releaseMarkdown: release,
        whatsNewMarkdown: whatsNew,
        downloads: _parseDownloads(downloadsText),
        checksums: _parseChecksums(release),
        minimumAppVersion: _parseMinimumVersion(release) ?? '1.0.0',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<dynamic> _getJson(HttpClient client, Uri uri) async {
    final request = await client.getUrl(uri);
    request.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('GitHub returned HTTP ${response.statusCode}', uri: uri);
    }
    return jsonDecode(await response.transform(utf8.decoder).join());
  }

  Future<String> _readRemote(HttpClient client, String? url) async {
    if (url == null || url.isEmpty) return '';
    final response = await client.getUrl(Uri.parse(url)).then((r) => r.close());
    if (response.statusCode != HttpStatus.ok) return '';
    return response.transform(utf8.decoder).join();
  }

  Map<String, String> _parseChecksums(String markdown) {
    final result = <String, String>{};
    final pattern = RegExp(r'^\s*[*-]\s*sha256_([a-zA-Z0-9_]+):\s*([a-fA-F0-9]{64})\s*$', multiLine: true);
    for (final match in pattern.allMatches(markdown)) {
      result[match.group(1)!.toLowerCase()] = match.group(2)!.toLowerCase();
    }
    return result;
  }

  String? _parseMinimumVersion(String markdown) {
    final match = RegExp(r'^\s*[*-]\s*min_app_version:\s*([v0-9.]+)', multiLine: true).firstMatch(markdown);
    return match?.group(1);
  }

  Map<String, String> _parseDownloads(String markdown) {
    final result = <String, String>{};
    String? key;
    for (final raw in const LineSplitter().convert(markdown)) {
      final line = raw.trim();
      final heading = RegExp(r'^###\s+([a-zA-Z0-9_]+)').firstMatch(line);
      if (heading != null) {
        key = heading.group(1)!.toLowerCase();
      } else if (key != null && line.startsWith('https://')) {
        result[key] = line;
        key = null;
      }
    }
    return result;
  }

  static List<int>? _version(String? value) {
    if (value == null) return null;
    final match = RegExp(r'^v?(\d+)\.(\d+)(?:\.(\d+))?$').firstMatch(value.trim());
    if (match == null) return null;
    return [int.parse(match.group(1)!), int.parse(match.group(2)!), int.parse(match.group(3) ?? '0')];
  }

  static int _compareVersions(String a, String b) {
    final av = _version(a) ?? [0, 0, 0];
    final bv = _version(b) ?? [0, 0, 0];
    for (var i = 0; i < 3; i++) {
      final compare = av[i].compareTo(bv[i]);
      if (compare != 0) return compare;
    }
    return 0;
  }
}
