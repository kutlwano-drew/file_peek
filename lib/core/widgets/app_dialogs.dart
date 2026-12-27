import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_glow/flutter_glow.dart';
import 'package:heroicons/heroicons.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:window_manager/window_manager.dart';

import '../services/desktop_entry_service.dart';

import '../../app/localization/app_localizations.dart';
class AppDialogs {
  static Future<T?> choice<T>(
    BuildContext context, {
    required String title,
    required String message,
    required List<Widget> actions,
    HeroIcons icon = HeroIcons.questionMarkCircle,
  }) {
    return showDialog<T>(
      context: context,
      builder: (dialogContext) {
        return _Shell(
          title: title,
          message: message,
          icon: icon,
          loader: LoadingAnimationWidget.hexagonDots(
            color: Theme.of(dialogContext).colorScheme.primary,
            size: 34,
          ),
          actions: actions,
        );
      },
    );
  }

  static Future<bool> confirmExit(BuildContext context) async {
    final l = AppLocalizations.of(context);

    return await showDialog<bool>(
          context: context,
          barrierDismissible: true,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: Colors.black.withOpacity(0.7),
            surfaceTintColor: Colors.transparent,
            title: LText(
              l.t('exitApplication'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            content: LText(
              l.t('exitConfirmation'),
              style: const TextStyle(color: Colors.white),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: LText(
                  l.t('cancel'),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: LText(
                  l.t('exit'),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ) ==
        true;
  }

  static Future<void> requestExit(BuildContext context) async {
    if (!await confirmExit(context)) return;
    if (!context.mounted) return;

    final shouldClose = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ShutdownCountdownDialog(),
    );

    if (shouldClose == true) {
      await windowManager.setPreventClose(false);
      await windowManager.destroy();
    }
  }

  static Future<void> desktopEntry(BuildContext context) async {
    final l = AppLocalizations.of(context);
    if (kIsWeb || !Platform.isLinux) {
      if (context.mounted) {
        await choice(
          context,
          title: l.t('desktopEntry'),
          message: l.t('desktopEntryLinuxOnly'),
          icon: HeroIcons.computerDesktop,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: LText(l.t('ok')),
            ),
          ],
        );
      }

      return;
    }

    if (!context.mounted) {
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return _Shell(
          title: l.t('creatingDesktopEntry'),
          message: l.t('registeringDesktopEntry'),
          icon: HeroIcons.computerDesktop,
          loader: null,
          actions: [],
        );
      },
    );

    try {
      final ok = await DesktopEntryService().createDesktopEntry();

      if (context.mounted) {
        Navigator.pop(context);
      }

      if (context.mounted) {
        await choice(
          context,
          title: ok ? l.t('desktopEntryCreatedTitle') : l.t('desktopEntryFailedTitle'),
          message: ok ? l.t('desktopEntrySuccessMessage') : l.t('desktopEntryFailureMessage'),
          icon: ok
              ? HeroIcons.checkCircle
              : HeroIcons.exclamationTriangle,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: LText(l.t('ok')),
            ),
          ],
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
      }

      if (context.mounted) {
        await choice(
          context,
          title: l.t('desktopEntryFailedTitle'),
          message: e.toString(),
          icon: HeroIcons.exclamationTriangle,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: LText(l.t('ok')),
            ),
          ],
        );
      }
    }
  }
}

class _ShutdownCountdownDialog extends StatefulWidget {
  const _ShutdownCountdownDialog();

  @override
  State<_ShutdownCountdownDialog> createState() =>
      _ShutdownCountdownDialogState();
}

class _ShutdownCountdownDialogState extends State<_ShutdownCountdownDialog> {
  Timer? _timer;
  int _secondsRemaining = 3;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_secondsRemaining <= 1) {
        timer.cancel();
        Navigator.of(context).pop(true);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return AlertDialog(
      backgroundColor: Colors.black.withOpacity(0.7),
      surfaceTintColor: Colors.transparent,
      title: LText(
        l.t('shuttingDown'),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LText(
              l.t('shutdownCountdown').replaceFirst(
                '{seconds}',
                '$_secondsRemaining',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: LText(
            l.t('cancel'),
            style: const TextStyle(color: Colors.white),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: LText(l.t('closeNow')),
        ),
      ],
    );
  }
}

class _Shell extends StatelessWidget {
  final String title;
  final String message;
  final HeroIcons icon;
  final Widget? loader;
  final List<Widget> actions;

  const _Shell({
    required this.title,
    required this.message,
    required this.icon,
    this.loader,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      backgroundColor: colorScheme.surface.withOpacity(0.96),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colorScheme.primary.withOpacity(0.20),
        ),
      ),
      titlePadding: const EdgeInsets.fromLTRB(
        24,
        22,
        24,
        0,
      ),
      contentPadding: const EdgeInsets.fromLTRB(
        24,
        18,
        24,
        8,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        20,
        8,
        20,
        18,
      ),
      title: Row(
        children: [
          HeroIcon(
            icon,
            color: colorScheme.primary,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GlowText(
              title,
              glowColor: colorScheme.primary,
              blurRadius: 0,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loader != null)
            Padding(
              padding: const EdgeInsets.only(
                bottom: 16,
              ),
              child: loader,
            ),
          LText(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colorScheme.onSurface,
              height: 1.45,
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      actions: [
        if (actions.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: actions,
          ),
      ],
    );
  }
}

