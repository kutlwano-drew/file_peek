import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui show TextDirection;

import 'package:flutter/material.dart';
import 'package:country_flags/country_flags.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:window_manager/window_manager.dart';
import 'package:heroicons/heroicons.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/services/app_preferences.dart';
import '../../../core/services/app_update_service.dart';
import '../../../app/constants/app_constants.dart';
import '../../../core/widgets/app_dialogs.dart';

import '../../../app/localization/app_localizations.dart';

class FilePeekAppBar extends StatefulWidget implements PreferredSizeWidget {
  final VoidCallback? onSelectFolder;
  final VoidCallback? onRefresh;
  final VoidCallback? onExportTree;
  final VoidCallback? onExportProject;
  final VoidCallback? onImportStructure;
  final VoidCallback? onCreateDesktopEntry;
  final bool canRefresh;
  final bool hasActiveFolder;

  const FilePeekAppBar({
    super.key,
    this.onSelectFolder,
    this.onRefresh,
    this.onExportTree,
    this.onExportProject,
    this.onImportStructure,
    this.onCreateDesktopEntry,
    this.canRefresh = false,
    this.hasActiveFolder = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  State<FilePeekAppBar> createState() => _FilePeekAppBarState();
}

class _FilePeekAppBarState extends State<FilePeekAppBar> {
  static const String _emailAddress = 'kutlwanodrew.dev@gmail.com';

  static const String _githubUrl = 'https://github.com/kutlwano-drew';

  static const String _xUrl = 'https://x.com/kutlwano_drew';

  static const String _tutorialUrl =
      'https://www.youtube.com/playlist?list=PLQtZdlx2Zcog';

  final LayerLink _fileLink = LayerLink();
  final LayerLink _viewLink = LayerLink();
  final LayerLink _toolsLink = LayerLink();
  final LayerLink _settingsLink = LayerLink();
  final LayerLink _aboutLink = LayerLink();
  final LayerLink _supportLink = LayerLink();
  final LayerLink _exitLink = LayerLink();

  OverlayEntry? _menuEntry;
  String? _activeMenu;
  Timer? _closeTimer;
  double? _downloadProgress;
  final ValueNotifier<double?> _downloadProgressValue = ValueNotifier<double?>(
    null,
  );
  bool _downloadComplete = false;

  @override
  void dispose() {
    _closeTimer?.cancel();
    _closeTimer = null;
    _downloadProgressValue.dispose();

    final entry = _menuEntry;
    _menuEntry = null;
    _activeMenu = null;

    if (entry != null && entry.mounted) {
      entry.remove();
    }

    super.dispose();
  }

  void _cancelClose() {
    _closeTimer?.cancel();
    _closeTimer = null;
  }

  void _scheduleClose() {
    _cancelClose();

    _closeTimer = Timer(const Duration(milliseconds: 260), () {
      if (!mounted) {
        return;
      }

      _removeMenu();
    });
  }

  void _removeMenu() {
    _cancelClose();

    final entry = _menuEntry;

    _menuEntry = null;
    _activeMenu = null;

    if (entry != null && entry.mounted) {
      entry.remove();
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _showMenu({
    required String menu,
    required LayerLink link,
    required List<_DesktopMenuItem> items,
  }) {
    if (!mounted) {
      return;
    }

    _cancelClose();

    if (_activeMenu == menu && _menuEntry != null) {
      return;
    }

    _removeMenu();

    if (!mounted) {
      return;
    }

    final overlay = Overlay.maybeOf(context);

    if (overlay == null) {
      return;
    }

    late final OverlayEntry entry;

    entry = OverlayEntry(
      builder: (overlayContext) {
        return Positioned.fill(
          child: Stack(
            children: [
              CompositedTransformFollower(
                link: link,
                showWhenUnlinked: false,
                targetAnchor:
                    Directionality.of(overlayContext) == ui.TextDirection.rtl
                    ? Alignment.bottomRight
                    : Alignment.bottomLeft,
                followerAnchor:
                    Directionality.of(overlayContext) == ui.TextDirection.rtl
                    ? Alignment.topRight
                    : Alignment.topLeft,
                offset: Offset.zero,
                child: MouseRegion(
                  onEnter: (_) {
                    if (!mounted) {
                      return;
                    }

                    _cancelClose();
                  },
                  onExit: (_) {
                    if (!mounted) {
                      return;
                    }

                    _scheduleClose();
                  },
                  child: _DesktopDropdown(
                    items: items,
                    onClose: _removeMenu,
                    onKeepOpen: _cancelClose,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    _menuEntry = entry;
    _activeMenu = menu;

    overlay.insert(entry);

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openExternal(String target) async {
    try {
      if (Platform.isWindows) {
        await Process.run('cmd', ['/c', 'start', '', target], runInShell: true);
      } else if (Platform.isMacOS) {
        await Process.run('open', [target]);
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', [target]);
      }
    } catch (_) {}
  }

  Future<void> _copyEmailAddress() async {
    await Clipboard.setData(const ClipboardData(text: _emailAddress));

    _removeMenu();
  }

  Future<void> _openEmailClient() async {
    final mailto = Uri(scheme: 'mailto', path: _emailAddress).toString();

    _removeMenu();

    await _openExternal(mailto);
  }

  MarkdownStyleSheet _markdownStyleSheet() {
    final theme = ThemeData.dark();
    final bodyMedium = theme.textTheme.bodyMedium;
    final markdownTheme = theme.copyWith(
      textTheme: theme.textTheme.copyWith(
        bodyMedium: (bodyMedium ?? const TextStyle()).copyWith(
          fontSize: bodyMedium?.fontSize ?? 14,
        ),
      ),
    );

    return MarkdownStyleSheet.fromTheme(markdownTheme);
  }

  Future<void> _showMarkdownFile(String title, String path) async {
    _removeMenu();

    final localizations = AppLocalizations.of(context);
    final language = localizations.locale.languageCode;
    final filename = path.split('/').last;

    // README and What's New have translations in assets/docs/i18n.
    // License and Release are intentionally loaded from their canonical
    // English assets, regardless of the currently selected UI language.
    final hasLocalizedDocument =
        filename == 'readme.md' || filename == 'whats_new.md';
    final localizedPath = hasLocalizedDocument && language != 'en'
        ? 'assets/docs/i18n/${language}_$filename'
        : path;

    String content;
    try {
      // Match the working asset-document implementation used by Drew's
      // Typing Speed Test: bundled Markdown files are loaded via rootBundle.
      try {
        content = await rootBundle.loadString(localizedPath);
      } catch (_) {
        // A translation may not exist for every document/language.
        // Fall back to the canonical asset rather than a filesystem path.
        content = await rootBundle.loadString(path);
      }
    } catch (error) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: Colors.black.withOpacity(0.92),
          title: LText(
            title,
            style: const TextStyle(color: Colors.white),
          ),
          content: LText(
            localizations.t('documentUnavailable'),
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: LText(localizations.t('ok')),
            ),
          ],
        ),
      );
      return;
    }

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black.withOpacity(0.88),
        child: SizedBox(
          width: 760,
          height: 620,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: LText(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white24, height: 1),
              Expanded(
                child: Markdown(
                  data: content,
                  selectable: true,
                  padding: const EdgeInsets.all(22),
                  styleSheet: _markdownStyleSheet().copyWith(
                    p: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                    h1: const TextStyle(color: Colors.white, fontSize: 25),
                    h2: const TextStyle(color: Colors.white, fontSize: 20),
                    h3: const TextStyle(color: Colors.white, fontSize: 17),
                    a: const TextStyle(color: Colors.lightBlueAccent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _checkForUpdates() async {
    final l = AppLocalizations.of(context);
    _removeMenu();
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    AppRelease? release;
    Object? failure;
    try {
      release = await AppUpdateService().checkForUpdate();
    } catch (e) {
      failure = e;
    }
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    if (failure != null) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: LText(l.t('updateCheckFailed')),
          content: LText('${l.t('updateCheckDetail')}\n$failure'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: LText(l.t('ok')),
            ),
          ],
        ),
      );
      return;
    }
    if (release == null) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: LText(l.t('upToDate')),
          content: LText(
            l
                .t('latestVersionMessage')
                .replaceAll('{version}', AppConstants.appVersion),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: LText(l.t('ok')),
            ),
          ],
        ),
      );
      return;
    }
    if (_compareVersionStrings(
          AppConstants.appVersion,
          release.minimumAppVersion,
        ) <
        0) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: LText(l.t('updateUnavailable')),
          content: LText(
            l
                .t('updateRequiresVersion')
                .replaceAll('{version}', release!.minimumAppVersion)
                .replaceAll('{current}', AppConstants.appVersion),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: LText(l.t('ok')),
            ),
          ],
        ),
      );
      return;
    }
    await _showUpdateAvailable(release);
  }

  int _compareVersionStrings(String a, String b) {
    List<int> parts(String value) => RegExp(
      r'\d+',
    ).allMatches(value).map((m) => int.parse(m.group(0)!)).toList();
    final left = parts(a);
    final right = parts(b);
    for (var i = 0; i < 3; i++) {
      final l = i < left.length ? left[i] : 0;
      final r = i < right.length ? right[i] : 0;
      if (l != r) return l.compareTo(r);
    }
    return 0;
  }

  Future<void> _showUpdateAvailable(AppRelease release) async {
    final l = AppLocalizations.of(context);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black.withOpacity(0.6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Colors.white24),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: SizedBox(
            width: 560,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.system_update_alt, color: Colors.white),
                    const SizedBox(width: 12),
                    LText(
                      l.t('updateAvailable'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LText(
                  l
                      .t('newVersionMessage')
                      .replaceAll('{version}', release.version)
                      .replaceAll('{current}', AppConstants.appVersion),
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(
                    child: Markdown(
                      data: release.whatsNewMarkdown.isEmpty
                          ? l.t('releaseNotesUnavailable')
                          : release.whatsNewMarkdown,
                      styleSheet: _markdownStyleSheet().copyWith(
                        p: const TextStyle(color: Colors.white70),
                        h1: const TextStyle(color: Colors.white, fontSize: 20),
                        h2: const TextStyle(color: Colors.white, fontSize: 17),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          backgroundColor: Colors.black.withOpacity(0.7),
                          side: const BorderSide(color: Colors.white),
                        ),
                        child: LText(l.t('cancel')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          _showReleaseInfo();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.black.withOpacity(0.7),
                          side: const BorderSide(color: Colors.white),
                        ),
                        child: LText(l.t('releaseInfo')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          _showDownloadChoices(release);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.black.withOpacity(0.7),
                          side: const BorderSide(color: Colors.white),
                        ),
                        child: LText(l.t('download')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showReleaseInfo() async {
    final l = AppLocalizations.of(context);
    await _showMarkdownFile(
      l.t('releaseInformation'),
      'assets/docs/release.md',
    );
  }

  List<(String, String, String)> _downloadOptions() {
    final platform = Platform.isLinux
        ? 'linux'
        : Platform.isWindows
        ? 'windows'
        : Platform.isMacOS
        ? 'macos'
        : Platform.isAndroid
        ? 'android'
        : 'ios';
    final all = <(String, String, String)>[
      ('linux_x64', 'Linux x64 binary download', 'linux'),
      ('linux_snap_binary', 'Snap binary download (.snap)', 'linux'),
      ('linux_arm64', 'Linux ARM64 binary', 'linux'),
      ('linux_deb', 'Linux amd64 (.deb)', 'linux'),
      ('linux_tar_gz', 'Linux x64 (.tar.gz)', 'linux'),
      ('linux_rpm', 'Linux x86_64 (.rpm)', 'linux'),
      ('linux_rpm_alt', 'Linux x86_64 RPM (alternate)', 'linux'),
      ('linux_snap', 'Snap Store', 'linux'),
      ('windows_x64', 'Windows x64 (.exe)', 'windows'),
      ('windows_portable', 'Windows portable (.zip)', 'windows'),
      ('windows_msi', 'Windows installer (.msi)', 'windows'),
      ('macos_arm64', 'macOS arm64 (.dmg)', 'macos'),
      ('macos_x64_zip', 'macOS x64 (.zip)', 'macos'),
      ('macos_x64_dmg', 'macOS x64 (.dmg)', 'macos'),
      ('android_apk', 'Android APK', 'android'),
      ('google_play', 'Google Play Store', 'android'),
      ('ios_ipa', 'iOS IPA', 'ios'),
      ('apple_store', 'Apple App Store', 'ios'),
    ];
    return [
      ...all.where((e) => e.$3 == platform),
      ...all.where((e) => e.$3 != platform),
    ];
  }

  Future<void> _showDownloadChoices(AppRelease release) async {
    final l = AppLocalizations.of(context);
    if (!mounted) return;
    final options = _downloadOptions();
    final recommendedKey = Platform.isLinux
        ? 'linux_x64'
        : Platform.isWindows
        ? 'windows_x64'
        : Platform.isMacOS
        ? 'macos_arm64'
        : Platform.isAndroid
        ? 'android_apk'
        : 'ios_ipa';
    final recommended = options.firstWhere((e) => e.$1 == recommendedKey);
    final others = options.where((e) => e.$1 != recommendedKey);
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: LText(l.t('chooseDownload')),
        content: SizedBox(
          width: 500,
          height: 440,
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: LText(
                  l.t('recommended'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.star),
                title: LText(recommended.$2),
                onTap: () {
                  Navigator.pop(c);
                  _startDownload(release, recommended.$1, recommended.$2);
                },
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: LText(
                  l.t('otherDownloads'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              for (final option in others)
                ListTile(
                  title: LText(option.$2),
                  subtitle: LText(option.$3.toUpperCase()),
                  onTap: () {
                    Navigator.pop(c);
                    _startDownload(release, option.$1, option.$2);
                  },
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: LText(l.t('cancel')),
          ),
        ],
      ),
    );
  }

  String? _downloadAlias(AppRelease release, String key) {
    const aliases = {
      'linux_x64': ['linux_binary', 'linux_appimage'],
      'linux_deb': ['linux_amd64_deb', 'linux_x64_deb'],
      'linux_tar_gz': ['linux_x64_tar_gz'],
      'linux_rpm': ['linux_x86_64_rpm', 'linux_x86_64_rpm_alt'],
      'windows_x64': ['windows_x64_exe'],
      'windows_portable': ['windows_portable_zip'],
      'macos_arm64': ['macos_universal'],
      'macos_x64_zip': ['macos_x64'],
      'macos_x64_dmg': ['macos_x64'],
    };
    for (final candidate in aliases[key] ?? const <String>[]) {
      final found = release.downloads[candidate];
      if (found != null) return found;
    }
    return null;
  }

  Future<void> _showDownloadProgress() async {
    final l = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: LText(l.t('downloadProgress')),
        content: ValueListenableBuilder<double?>(
          valueListenable: _downloadProgressValue,
          builder: (_, progress, __) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(value: progress),
              const SizedBox(height: 12),
              LText('${((progress ?? 0) * 100).toStringAsFixed(0)}%'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: LText(l.t('close')),
          ),
        ],
      ),
    );
  }

  String? _expectedChecksum(AppRelease release, String key) {
    const names = {
      'linux_x64': 'linux_x64',
      'linux_deb': 'linux_amd64',
      'linux_tar_gz': 'linux_x64',
      'linux_rpm': 'linux_x86_64',
      'windows_x64': 'windows_x64',
      'windows_portable': 'windows_x64',
      'windows_msi': 'windows_x64',
      'macos_arm64': 'macos_arm64',
      'macos_x64_zip': 'macos_x64',
      'macos_x64_dmg': 'macos_x64',
      'android_apk': 'android_apk',
      'ios_ipa': 'ios_ipa',
    };
    final name = names[key];
    return name == null ? null : release.checksums[name];
  }

  Future<String?> _sha256(File file) async {
    try {
      ProcessResult result;
      if (Platform.isWindows) {
        result = await Process.run('certutil', [
          '-hashfile',
          file.path,
          'SHA256',
        ]);
      } else if (Platform.isMacOS) {
        result = await Process.run('shasum', ['-a', '256', file.path]);
      } else {
        result = await Process.run('sha256sum', [file.path]);
      }
      if (result.exitCode != 0) return null;
      final match = RegExp(
        r'[a-fA-F0-9]{64}',
      ).firstMatch(result.stdout.toString());
      return match?.group(0)?.toLowerCase();
    } catch (_) {
      return null;
    }
  }

  Future<void> _startDownload(
    AppRelease release,
    String key,
    String label,
  ) async {
    final l = AppLocalizations.of(context);
    final url = release.downloads[key] ?? _downloadAlias(release, key);
    if (url == null) {
      if (mounted)
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: LText(l.t('downloadUnavailable')),
            content: LText(
              l.t('downloadUrlMissing').replaceAll('{file}', label),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: LText(l.t('ok')),
              ),
            ],
          ),
        );
      return;
    }
    if (key.contains('store') ||
        key == 'google_play' ||
        key == 'apple_store' ||
        key == 'linux_snap') {
      await _openExternal(url);
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return;
    setState(() {
      _downloadProgress = 0;
      _downloadComplete = false;
    });
    _downloadProgressValue.value = 0;
    final client = HttpClient();
    try {
      final request = await client.getUrl(uri);
      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300)
        throw HttpException('Download failed: HTTP ${response.statusCode}');
      final filename = uri.pathSegments.isEmpty
          ? 'filepeek-update'
          : uri.pathSegments.last;
      final target = File('${Directory.systemTemp.path}/$filename');
      final sink = target.openWrite();
      var received = 0;
      final total = response.contentLength;
      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        if (mounted && total > 0) {
          final progress = (received / total).clamp(0.0, 1.0);
          setState(() => _downloadProgress = progress);
          _downloadProgressValue.value = progress;
        }
      }
      await sink.close();
      final expectedHash = _expectedChecksum(release, key);
      if (expectedHash != null) {
        final actualHash = await _sha256(target);
        if (actualHash == null ||
            actualHash.toLowerCase() != expectedHash.toLowerCase()) {
          await target.delete().catchError((_) => target);
          throw const FormatException(
            'The downloaded file failed its SHA-256 integrity check. The installer was not opened.',
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _downloadProgress = 1;
        _downloadComplete = true;
      });
      _downloadProgressValue.value = 1;
      var handedOff = false;
      if (Platform.isLinux) {
        if (filename.toLowerCase().endsWith('.appimage')) {
          await Process.run('chmod', ['+x', target.path]);
          final result = await Process.start(target.path, []);
          handedOff = result.pid > 0;
        } else {
          final result = await Process.start('xdg-open', [target.path]);
          handedOff = result.pid > 0;
        }
      } else if (Platform.isMacOS) {
        final result = await Process.start('open', [target.path]);
        handedOff = result.pid > 0;
      } else if (Platform.isWindows) {
        final lower = filename.toLowerCase();
        final result = lower.endsWith('.msi')
            ? await Process.start('msiexec', ['/i', target.path])
            : lower.endsWith('.zip')
            ? await Process.start('explorer.exe', [target.path])
            : await Process.start(target.path, []);
        handedOff = result.pid > 0;
      }
      if (!mounted) return;
      if (handedOff) {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (c) => AlertDialog(
            title: LText(l.t('readyToUpdate')),
            content: LText(l.t('installerHandoff')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: LText(l.t('cancel')),
              ),
              FilledButton(
                onPressed: () async {
                  Navigator.pop(c);
                  await windowManager.setPreventClose(false);
                  await windowManager.destroy();
                },
                child: LText(l.t('closeAndUpdate')),
              ),
            ],
          ),
        );
      } else {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: LText(l.t('downloadComplete')),
            content: LText('${l.t('manualInstall')}\n${target.path}'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: LText(l.t('ok')),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted)
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: LText(l.t('downloadFailed')),
            content: LText(e.toString()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: LText(l.t('ok')),
              ),
            ],
          ),
        );
    } finally {
      client.close(force: true);
      if (mounted) {
        setState(() {
          _downloadProgress = null;
          _downloadComplete = false;
        });
        _downloadProgressValue.value = null;
      }
    }
  }

  List<_DesktopMenuItem> _aboutItems(AppLocalizations l) => [
    _DesktopMenuItem(
      icon: HeroIcons.informationCircle,
      label: l.t('aboutApp'),
      onTap: () =>
          _showMarkdownFile(l.t('aboutFilePeek'), 'assets/docs/readme.md'),
    ),
    _DesktopMenuItem(
      icon: HeroIcons.codeBracket,
      label: l.t('developer'),
      children: [
        _DesktopMenuItem(
          icon: HeroIcons.codeBracket,
          label: l.t('github'),
          onTap: () {
            _removeMenu();
            _openExternal('https://github.com/kutlwano-drew');
          },
        ),
        _DesktopMenuItem(
          icon: HeroIcons.share,
          label: 'X',
          onTap: () {
            _removeMenu();
            _openExternal('https://x.com/kutlwano_drew');
          },
        ),
      ],
    ),
    _DesktopMenuItem(
      icon: HeroIcons.documentText,
      label: l.t('license'),
      children: [
        _DesktopMenuItem(
          icon: HeroIcons.bookOpen,
          label: l.t('viewLicense'),
          onTap: () =>
              _showMarkdownFile(l.t('license'), 'assets/docs/license.md'),
        ),
      ],
    ),
    _DesktopMenuItem(
      icon: HeroIcons.sparkles,
      label: l.t('whatsNew'),
      children: [
        _DesktopMenuItem(
          icon: HeroIcons.documentText,
          label: l.t('viewWhatsNew'),
          onTap: () =>
              _showMarkdownFile(l.t('whatsNew'), 'assets/docs/whats_new.md'),
        ),
      ],
    ),
    _DesktopMenuItem(
      icon: HeroIcons.globeAlt,
      label: l.t('linuxGuiProject'),
      children: [
        _DesktopMenuItem(
          icon: HeroIcons.globeAlt,
          label: l.t('viewWebsite'),
          onTap: () {
            _removeMenu();
            _openExternal('https://lgui.web.app');
          },
        ),
        _DesktopMenuItem(
          icon: HeroIcons.codeBracket,
          label: l.t('github'),
          onTap: () {
            _removeMenu();
            _openExternal('https://github.com/kutlwano-drew/linux_gui_project');
          },
        ),
        _DesktopMenuItem(
          icon: HeroIcons.play,
          label: l.t('youtube'),
          onTap: () {
            _removeMenu();
            _openExternal('https://www.youtube.com/@linuxguiproject');
          },
        ),
      ],
    ),
    _DesktopMenuItem(
      icon: HeroIcons.arrowPath,
      label: l.t('update'),
      children: [
        _DesktopMenuItem(
          icon: HeroIcons.cloudArrowDown,
          label: l.t('checkForUpdates'),
          onTap: _checkForUpdates,
        ),
      ],
    ),
  ];

  List<_DesktopMenuItem> _supportItems(AppLocalizations l) => [
    _DesktopMenuItem(
      icon: HeroIcons.heart,
      label: l.t('supportOnKofi'),
      onTap: () {
        _removeMenu();
        _openExternal('https://ko-fi.com/kutlwanodrew');
      },
    ),
  ];

  List<_DesktopMenuItem> _fileItems(AppLocalizations l) {
    return [
      _DesktopMenuItem(
        icon: HeroIcons.folderOpen,
        label: l.t('selectFolder'),
        onTap: () {
          _removeMenu();
          widget.onSelectFolder?.call();
        },
      ),
      _DesktopMenuItem(
        icon: HeroIcons.arrowPath,
        label: l.t('refresh'),
        enabled: widget.canRefresh,
        onTap: () {
          _removeMenu();
          widget.onRefresh?.call();
        },
      ),
      const _DesktopMenuItem.separator(),
      _DesktopMenuItem(
        icon: HeroIcons.arrowDownTray,
        label: l.t('exportTree'),
        enabled: widget.hasActiveFolder,
        onTap: () {
          _removeMenu();
          widget.onExportTree?.call();
        },
      ),
      _DesktopMenuItem(
        icon: HeroIcons.documentArrowDown,
        label: l.t('exportProject'),
        enabled: widget.hasActiveFolder,
        onTap: () {
          _removeMenu();
          widget.onExportProject?.call();
        },
      ),
      const _DesktopMenuItem.separator(),
      _DesktopMenuItem(
        icon: HeroIcons.folderPlus,
        label: l.t('importStructure'),
        onTap: () {
          _removeMenu();
          widget.onImportStructure?.call();
        },
      ),
    ];
  }

  List<_DesktopMenuItem> _viewItems(AppLocalizations l) {
    return [
      _DesktopMenuItem(
        icon: HeroIcons.arrowPath,
        label: l.t('refresh'),
        enabled: widget.canRefresh,
        onTap: () {
          _removeMenu();

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) {
              return;
            }

            widget.onRefresh?.call();
          });
        },
      ),
    ];
  }

  List<_DesktopMenuItem> _toolsItems(AppLocalizations l) {
    return [
      _DesktopMenuItem(
        icon: HeroIcons.folderPlus,
        label: l.t('importStructure'),
        onTap: () {
          _removeMenu();
          widget.onImportStructure?.call();
        },
      ),
      _DesktopMenuItem(
        icon: HeroIcons.computerDesktop,
        label: l.t('createDesktopEntry'),
        onTap: () async {
          _removeMenu();

          if (!mounted) {
            return;
          }

          await AppDialogs.desktopEntry(context);
        },
      ),
    ];
  }

  List<_DesktopMenuItem> _settingsItems(
    AppLocalizations l,
    AppPreferences preferences,
  ) {
    final isLight = preferences.themeMode == 'light';

    final selectedCountryCode = switch (preferences.languageCode) {
      'tn' => 'BW',
      'hi' => 'IN',
      'ar' => 'SA',
      'zh' => 'CN',
      _ => 'US',
    };

    const languageOptions = [
      ('en', 'US', 'English'),
      ('tn', 'BW', 'Setswana'),
      ('hi', 'IN', 'हिन्दी'),
      ('ar', 'SA', 'العربية'),
      ('zh', 'CN', '中文'),
    ];

    return [
      _DesktopMenuItem(
        icon: HeroIcons.globeAlt,
        leading: CountryFlag.fromCountryCode(
          selectedCountryCode,
          theme: const ImageTheme(width: 22, height: 16),
        ),
        label: l.t('language'),
        children: languageOptions.map((option) {
          return _DesktopMenuItem(
            icon: HeroIcons.globeAlt,
            leading: CountryFlag.fromCountryCode(
              option.$2,
              theme: const ImageTheme(width: 22, height: 16),
            ),
            label: option.$3,
            trailingText: preferences.languageCode == option.$1 ? '✓' : null,
            onTap: () async {
              await preferences.setLanguage(option.$1);
              if (!mounted) return;
              await context.setLocale(Locale(option.$1));
              _removeMenu();
            },
          );
        }).toList(),
      ),
      _DesktopMenuItem(
        icon: isLight ? HeroIcons.sun : HeroIcons.moon,
        label: isLight ? l.t('light') : l.t('dark'),
        onTap: () {
          preferences.setTheme(isLight ? 'dark' : 'light');
          _removeMenu();
        },
      ),
    ];
  }

  List<_DesktopMenuItem> _tutorialItems(AppLocalizations l) {
    return [
      _DesktopMenuItem(
        icon: HeroIcons.play,
        label: l.t('watchYoutube'),
        youtube: true,
        onTap: () {
          _removeMenu();

          _openExternal(_tutorialUrl);
        },
      ),
    ];
  }

  List<_DesktopMenuItem> _developerItems(AppLocalizations l) {
    return [
      _DesktopMenuItem(
        icon: HeroIcons.heart,
        label: l.t('support'),
        onTap: () {
          _removeMenu();

          _openExternal('https://ko-fi.com/kutlwanodrew');
        },
      ),
      _DesktopMenuItem(
        icon: HeroIcons.share,
        label: l.t('socials'),
        children: [
          _DesktopMenuItem(
            icon: HeroIcons.codeBracket,
            label: l.t('viewGithub'),
            onTap: () {
              _removeMenu();

              _openExternal(_githubUrl);
            },
          ),
          _DesktopMenuItem(
            icon: HeroIcons.xMark,
            label: l.t('viewX'),
            onTap: () {
              _removeMenu();

              _openExternal(_xUrl);
            },
          ),
          _DesktopMenuItem(
            icon: HeroIcons.envelope,
            label: l.t('email'),
            children: [
              _DesktopMenuItem(
                icon: HeroIcons.clipboardDocument,
                label: l.t('copyEmail'),
                onTap: _copyEmailAddress,
              ),
              _DesktopMenuItem(
                icon: HeroIcons.envelopeOpen,
                label: l.t('openEmailApp'),
                onTap: _openEmailClient,
              ),
            ],
          ),
        ],
      ),
    ];
  }

  List<_DesktopMenuItem> _exitItems(AppLocalizations l) {
    return [
      _DesktopMenuItem(
        icon: HeroIcons.power,
        label: l.t('exit'),
        destructive: true,
        onTap: () async {
          _removeMenu();

          if (!mounted) {
            return;
          }

          await AppDialogs.requestExit(context);
        },
      ),
    ];
  }

  void _openMenu({
    required String menu,
    required LayerLink link,
    required List<_DesktopMenuItem> items,
  }) {
    if (!mounted) {
      return;
    }

    _showMenu(menu: menu, link: link, items: items);
  }

  Widget _menuLabel({
    required String menu,
    required String label,
    required LayerLink link,
    required List<_DesktopMenuItem> items,
  }) {
    final selected = _activeMenu == menu;

    return CompositedTransformTarget(
      link: link,
      child: MouseRegion(
        onEnter: (_) {
          if (!mounted) {
            return;
          }

          _cancelClose();

          _openMenu(menu: menu, link: link, items: items);
        },
        onExit: (_) {
          if (!mounted) {
            return;
          }

          _scheduleClose();
        },
        child: InkWell(
          onTap: () {
            if (!mounted) {
              return;
            }

            if (selected) {
              _removeMenu();
            } else {
              _openMenu(menu: menu, link: link, items: items);
            }
          },
          hoverColor: Colors.lightBlue,
          borderRadius: BorderRadius.circular(7),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              color: selected
                  ? Colors.lightBlue
                  : Theme.of(context).brightness == Brightness.light
                  ? Colors.white
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
            ),
            child: LText(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: selected
                    ? Colors.white
                    : Theme.of(context).brightness == Brightness.light
                    ? Colors.black
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return Consumer<AppPreferences>(
      builder: (context, preferences, _) {
        return AppBar(
          automaticallyImplyLeading: false,
          toolbarHeight: 56,
          titleSpacing: 12,
          actions: [
            if (_downloadProgress != null)
              IconButton(
                tooltip: l.t('downloadProgress'),
                onPressed: _showDownloadProgress,
                icon: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        value: _downloadProgress,
                        strokeWidth: 2.5,
                      ),
                    ),
                    const Icon(Icons.download, size: 15),
                  ],
                ),
              ),
          ],
          title: Row(
            children: [
              _menuLabel(
                menu: 'file',
                label: l.t('file'),
                link: _fileLink,
                items: _fileItems(l),
              ),
              _menuLabel(
                menu: 'view',
                label: l.t('view'),
                link: _viewLink,
                items: _viewItems(l),
              ),
              _menuLabel(
                menu: 'tools',
                label: l.t('tools'),
                link: _toolsLink,
                items: _toolsItems(l),
              ),
              _menuLabel(
                menu: 'settings',
                label: l.t('settings'),
                link: _settingsLink,
                items: _settingsItems(l, preferences),
              ),
              _menuLabel(
                menu: 'about',
                label: l.t('about'),
                link: _aboutLink,
                items: _aboutItems(l),
              ),
              _menuLabel(
                menu: 'support',
                label: l.t('support'),
                link: _supportLink,
                items: _supportItems(l),
              ),
              _menuLabel(
                menu: 'exit',
                label: l.t('exit'),
                link: _exitLink,
                items: _exitItems(l),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DesktopDropdown extends StatelessWidget {
  final List<_DesktopMenuItem> items;
  final VoidCallback onClose;
  final VoidCallback onKeepOpen;

  const _DesktopDropdown({
    required this.items,
    required this.onClose,
    required this.onKeepOpen,
  });

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    return Material(
      elevation: 12,
      color: isLight ? Colors.white : AppColors.surfaceDark.withOpacity(0.97),
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: 210,
          maxWidth: 310,
          maxHeight: MediaQuery.sizeOf(context).height - 60,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: items.map((item) {
                if (item.isSeparator) {
                  return Divider(
                    height: 9,
                    thickness: 0.4,
                    color: isLight ? Colors.black : Colors.white24,
                    indent: 10,
                    endIndent: 10,
                  );
                }

                if (item.children != null) {
                  return _DesktopSubmenuRow(
                    item: item,
                    onClose: onClose,
                    onKeepOpen: onKeepOpen,
                  );
                }

                return _DesktopMenuRow(item: item, onClose: onClose);
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopMenuRow extends StatefulWidget {
  final _DesktopMenuItem item;
  final VoidCallback onClose;

  const _DesktopMenuRow({required this.item, required this.onClose});

  @override
  State<_DesktopMenuRow> createState() => _DesktopMenuRowState();
}

class _DesktopMenuRowState extends State<_DesktopMenuRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    final enabled = widget.item.enabled;
    final hovered = enabled && _hovered;
    final isYoutube = widget.item.youtube;

    final normalTextColor = !enabled
        ? (isLight ? Colors.black38 : Colors.white38)
        : widget.item.destructive
        ? Colors.red
        : isYoutube
        ? Colors.white
        : isLight
        ? Colors.black
        : Colors.white;

    final normalIconColor = !enabled
        ? (isLight ? Colors.black38 : Colors.white38)
        : widget.item.destructive
        ? Colors.red
        : isYoutube
        ? Colors.white
        : isLight
        ? Colors.black
        : Colors.white;

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (enabled) {
          setState(() {
            _hovered = true;
          });
        }
      },
      onExit: (_) {
        setState(() {
          _hovered = false;
        });
      },
      child: GestureDetector(
        onTap: enabled
            ? () {
                widget.item.onTap?.call();
              }
            : null,
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: hovered
                ? Colors.lightBlue
                : isYoutube
                ? Colors.redAccent
                : Colors.transparent,
          ),
          child: Row(
            children: [
              if (widget.item.leading != null)
                SizedBox(width: 18, height: 18, child: widget.item.leading!)
              else
                HeroIcon(
                  widget.item.icon,
                  size: 18,
                  color: hovered ? Colors.white : normalIconColor,
                ),
              const SizedBox(width: 12),
              Expanded(
                child: LText(
                  widget.item.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: hovered ? Colors.white : normalTextColor,
                  ),
                ),
              ),
              if (widget.item.trailingText != null)
                LText(
                  widget.item.trailingText!,
                  style: TextStyle(
                    fontSize: 11,
                    color: hovered
                        ? Colors.white70
                        : isLight
                        ? Colors.black38
                        : Colors.white38,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopSubmenuRow extends StatefulWidget {
  final _DesktopMenuItem item;
  final VoidCallback onClose;
  final VoidCallback onKeepOpen;

  const _DesktopSubmenuRow({
    required this.item,
    required this.onClose,
    required this.onKeepOpen,
  });

  @override
  State<_DesktopSubmenuRow> createState() => _DesktopSubmenuRowState();
}

class _DesktopSubmenuRowState extends State<_DesktopSubmenuRow> {
  OverlayEntry? _submenuEntry;
  Timer? _closeTimer;
  double? _downloadProgress;
  final ValueNotifier<double?> _downloadProgressValue = ValueNotifier<double?>(
    null,
  );
  bool _downloadComplete = false;
  bool _hovered = false;

  void _cancelClose() {
    _closeTimer?.cancel();
    _closeTimer = null;
  }

  void _scheduleClose() {
    _cancelClose();

    _closeTimer = Timer(const Duration(milliseconds: 180), _removeSubmenu);
  }

  void _removeSubmenu() {
    _cancelClose();

    final entry = _submenuEntry;
    _submenuEntry = null;

    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }

  void _showSubmenu() {
    _cancelClose();
    widget.onKeepOpen();

    if (_submenuEntry != null) {
      return;
    }

    final renderBox = context.findRenderObject() as RenderBox?;

    final overlay = Overlay.maybeOf(context);

    if (renderBox == null || overlay == null) {
      return;
    }

    final overlayRenderObject = overlay.context.findRenderObject();

    if (overlayRenderObject == null) {
      return;
    }

    final topLeft = renderBox.localToGlobal(
      Offset.zero,
      ancestor: overlayRenderObject,
    );

    final isRtl = Directionality.of(context) == ui.TextDirection.rtl;
    final screenSize = MediaQuery.sizeOf(context);
    const submenuWidth = 310.0;
    final desiredLeft = isRtl
        ? topLeft.dx - submenuWidth - 4
        : topLeft.dx + renderBox.size.width + 4;
    final submenuLeft = desiredLeft.clamp(
      0.0,
      (screenSize.width - submenuWidth).clamp(0.0, screenSize.width),
    );
    final submenuTop = topLeft.dy.clamp(
      0.0,
      (screenSize.height - 80.0).clamp(0.0, screenSize.height),
    );

    final children = widget.item.children ?? const <_DesktopMenuItem>[];

    late final OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) {
        final isLight = Theme.of(context).brightness == Brightness.light;

        return Positioned(
          left: submenuLeft,
          top: submenuTop,
          child: MouseRegion(
            onEnter: (_) {
              _cancelClose();
              widget.onKeepOpen();
            },
            onExit: (_) {
              _scheduleClose();
              widget.onKeepOpen();
            },
            child: Material(
              elevation: 12,
              color: isLight
                  ? Colors.white
                  : AppColors.surfaceDark.withOpacity(0.97),
              borderRadius: BorderRadius.circular(8),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 210, maxWidth: 310),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final child in children)
                        if (child.isSeparator)
                          Divider(
                            height: 9,
                            thickness: 0.4,
                            color: isLight ? Colors.black : Colors.white24,
                            indent: 10,
                            endIndent: 10,
                          )
                        else if (child.children != null)
                          _DesktopSubmenuRow(
                            item: child,
                            onClose: () {
                              _removeSubmenu();
                              widget.onClose();
                            },
                            onKeepOpen: _cancelClose,
                          )
                        else
                          _DesktopMenuRow(
                            item: child,
                            onClose: () {
                              _removeSubmenu();
                              widget.onClose();
                            },
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    _submenuEntry = entry;

    overlay.insert(entry);
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    _removeSubmenu();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        setState(() {
          _hovered = true;
        });

        _showSubmenu();
      },
      onExit: (_) {
        setState(() {
          _hovered = false;
        });

        _scheduleClose();
      },
      child: GestureDetector(
        onTap: _showSubmenu,
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: _hovered ? Colors.lightBlue : Colors.transparent,
          ),
          child: Row(
            children: [
              if (widget.item.leading != null)
                SizedBox(width: 18, height: 18, child: widget.item.leading!)
              else
                HeroIcon(
                  widget.item.icon,
                  size: 18,
                  color: _hovered
                      ? Colors.white
                      : isLight
                      ? Colors.black
                      : Colors.white,
                ),
              const SizedBox(width: 12),
              Expanded(
                child: LText(
                  widget.item.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: _hovered
                        ? Colors.white
                        : isLight
                        ? Colors.black
                        : Colors.white,
                  ),
                ),
              ),
              HeroIcon(
                HeroIcons.chevronRight,
                size: 16,
                color: _hovered
                    ? Colors.white
                    : isLight
                    ? Colors.black
                    : Colors.white70,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopMenuItem {
  final HeroIcons icon;
  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  final bool destructive;
  final String? trailingText;
  final Widget? leading;
  final bool isSeparator;
  final bool youtube;
  final List<_DesktopMenuItem>? children;

  const _DesktopMenuItem({
    required this.icon,
    required this.label,
    this.onTap,
    this.enabled = true,
    this.destructive = false,
    this.trailingText,
    this.leading,
    this.youtube = false,
    this.children,
    this.isSeparator = false,
  });

  const _DesktopMenuItem.separator()
    : icon = HeroIcons.minus,
      label = '',
      onTap = null,
      enabled = false,
      destructive = false,
      trailingText = null,
      leading = null,
      youtube = false,
      isSeparator = true,
      children = null;
}
