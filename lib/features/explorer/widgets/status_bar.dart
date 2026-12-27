import 'package:flutter/material.dart';
import '../../../core/models/project_statistics.dart';
import '../../../core/models/file_node.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';

import '../../../app/localization/app_localizations.dart';
class StatusBar extends StatelessWidget {
  final ProjectStatistics statistics;
  final FileNode? selectedFile;

  const StatusBar({
    super.key,
    required this.statistics,
    required this.selectedFile,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      color: AppColors.surfaceLightDark,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              LText(l.t('foldersCount', {'count': '${statistics.totalFolders}'} ), style: const TextStyle(fontSize: 10, color: Colors.white)),
              const SizedBox(width: AppSpacing.md),
              LText(l.t('filesCount', {'count': '${statistics.totalFiles}'} ), style: const TextStyle(fontSize: 10, color: Colors.white)),
              const SizedBox(width: AppSpacing.md),
              LText(l.t('sizeValue', {'size': statistics.formattedTotalSize} ), style: const TextStyle(fontSize: 10, color: Colors.white)),
            ],
          ),
          if (selectedFile != null)
            LText(
              l.t('selectedFileValue', {'name': selectedFile!.name, 'size': selectedFile!.formattedSize}),
              style: const TextStyle(fontSize: 10, color: Colors.white),
            ),
        ],
      ),
    );
  }
}

