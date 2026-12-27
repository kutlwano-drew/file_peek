import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:heroicons/heroicons.dart';
import 'package:provider/provider.dart';
import '../../../core/models/file_node.dart';
import '../../../core/models/project_statistics.dart';
import '../../../core/services/directory_scanner.dart';
import '../../../core/services/file_reader.dart';
import '../../../core/services/search_service.dart';
import '../../../core/services/app_preferences.dart';
import '../../export/dialogs/export_project_dialog.dart';
import '../../export/dialogs/export_tree_dialog.dart';

import '../../../app/localization/app_localizations.dart';
class ExplorerController extends ChangeNotifier {
  FileNode? _rootNode, _selectedFileNode;
  FileReaderResult? _filePreviewResult;
  ProjectStatistics _statistics = ProjectStatistics.empty();
  bool _isLoading = false, _isTerminalVisible = false;
  String? _loadingMessage;
  String _searchQuery = '';
  List<FileNode> _searchResults = [];
  double _terminalHeight = 200;
  FileNode? get rootNode => _rootNode;
  FileNode? get selectedFileNode => _selectedFileNode;
  FileReaderResult? get filePreviewResult => _filePreviewResult;
  ProjectStatistics get statistics => _statistics;
  bool get isLoading => _isLoading;
  String? get loadingMessage => _loadingMessage;
  String get searchQuery => _searchQuery;
  List<FileNode> get searchResults => _searchResults;
  bool get includeHidden => false;
  bool get isTerminalVisible => _isTerminalVisible;
  double get terminalHeight => _terminalHeight;
  String get currentDirectoryPath => _rootNode?.path ?? '';
  Future<void> pickAndScanDirectory(BuildContext c) async {
    final prefs = c.read<AppPreferences>();
    try {
      final path = await FilePicker.getDirectoryPath();
      if (path == null) return;
      _setLoading(true, AppLocalizations.of(c).t('scanningDirectory'));
      final r = await DirectoryScanner.scanDirectory(
        path,
        includeHidden: prefs.includeHidden,
        maxDepth: prefs.maxDepth,
        onProgress: (p) {
          _loadingMessage = AppLocalizations.of(c).t('scanningFile', {'name': p.split(Platform.pathSeparator).last});
          notifyListeners();
        },
      );
      _rootNode = r.rootNode;
      _statistics = r.stats;
      _selectedFileNode = null;
      _filePreviewResult = null;
      _searchQuery = '';
      _searchResults = [];
    } catch (e) {
      _showError(c, AppLocalizations.of(c).t('failedOpenDirectory', {'error': '$e'}));
    } finally {
      _setLoading(false, null);
    }
  }

  Future<void> refreshCurrentDirectory(BuildContext c) async {
    if (_rootNode == null) return;
    try {
      _setLoading(true, AppLocalizations.of(c).t('refreshingDirectory'));
      final r = await DirectoryScanner.scanDirectory(
        _rootNode!.path,
        includeHidden: c.read<AppPreferences>().includeHidden,
        maxDepth: c.read<AppPreferences>().maxDepth,
      );
      _rootNode = r.rootNode;
      _statistics = r.stats;
      _showSuccess(c, AppLocalizations.of(c).t('directoryRefreshed'));
    } catch (e) {
      _showError(c, AppLocalizations.of(c).t('refreshFailed', {'error': '$e'}));
    } finally {
      _setLoading(false, null);
    }
  }

  Future<void> selectFile(FileNode n, BuildContext c) async {
    if (n.isDirectory) {
      n.isExpanded = !n.isExpanded;
      notifyListeners();
      return;
    }
    _selectedFileNode = n;
    _filePreviewResult = null;
    _setLoading(true, AppLocalizations.of(c).t('loadingFilePreview'));
    try {
      _filePreviewResult = await FileReader.readFile(n.path);
    } catch (e) {
      _filePreviewResult = FileReaderResult(
        content: '',
        isBinary: true,
        isLargeFile: false,
        lineCount: 0,
        wordCount: 0,
        charCount: 0,
      );
      _showError(c, AppLocalizations.of(c).t('unableReadNamedFile', {'name': n.name, 'error': '$e'}));
    } finally {
      _setLoading(false, null);
    }
  }

  void updateSearchQuery(String q) {
    _searchQuery = q;
    _searchResults = _rootNode == null
        ? []
        : SearchService.searchNodes(_rootNode!, q);
    notifyListeners();
  }

  void toggleTerminal() {
    _isTerminalVisible = !_isTerminalVisible;
    notifyListeners();
  }

  void updateTerminalHeight(double d) {
    _terminalHeight = (_terminalHeight - d).clamp(100, 500);
    notifyListeners();
  }

  void exportTree(BuildContext c) {
    if (_rootNode == null) return;
    showDialog(
      context: c,
      builder: (_) => ExportTreeDialog(rootNode: _rootNode!),
    );
  }

  void exportProject(BuildContext c) {
    if (_rootNode == null) return;
    showDialog(
      context: c,
      builder: (_) => ExportProjectDialog(rootNode: _rootNode!),
    );
  }

  void _setLoading(bool v, String? m) {
    _isLoading = v;
    _loadingMessage = m;
    notifyListeners();
  }

  void _showError(BuildContext c, String m) {
    if (!c.mounted) {
      return;
    }

    final message = AppLocalizations.of(c).display(_friendlyMessage(m));

    final width = MediaQuery.sizeOf(c).width * 0.5;

    ScaffoldMessenger.of(c)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          width: width,
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.redAccent,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const HeroIcon(
                HeroIcons.exclamationCircle,
                size: 21,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LText(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  void _showSuccess(BuildContext c, String m) {
    if (!c.mounted) {
      return;
    }

    final message = AppLocalizations.of(c).display(_friendlyMessage(m));

    final width = MediaQuery.sizeOf(c).width * 0.5;

    ScaffoldMessenger.of(c)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          width: width,
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.green,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const HeroIcon(
                HeroIcons.checkCircle,
                size: 21,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LText(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  String _friendlyMessage(String message) {
    final value = message.trim();

    switch (value) {
      case 'No folder selected':
        return 'Please select a folder first.';

      case 'No file selected':
        return 'Please select a file first.';

      case 'No active folder':
        return 'Please open a folder first.';

      case 'Folder does not exist':
        return 'That folder could not be found.';

      case 'File does not exist':
        return 'That file could not be found.';

      case 'Permission denied':
        return 'File Peek does not have permission to access this location.';

      case 'Failed to refresh':
        return 'The folder could not be refreshed. Please try again.';

      case 'Failed to export':
        return 'The export could not be completed. Please try again.';

      case 'Failed to import':
        return 'The structure could not be imported. Please check the file and try again.';

      default:
        return value;
    }
  }
}

