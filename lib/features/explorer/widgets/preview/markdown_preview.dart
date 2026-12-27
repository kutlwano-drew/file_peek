import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

class MarkdownPreview extends StatelessWidget {
  final String content;

  const MarkdownPreview({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    // flutter_markdown asserts that bodyMedium.fontSize is non-null.
    final base = (textTheme.bodyMedium ?? const TextStyle(fontSize: 14))
        .copyWith(
          fontSize: textTheme.bodyMedium?.fontSize ?? 14,
          color: textTheme.bodyMedium?.color ?? theme.colorScheme.onSurface,
        );
    final markdownStyle = MarkdownStyleSheet.fromTheme(theme.copyWith(
      textTheme: textTheme.copyWith(bodyMedium: base),
    )).copyWith(
      p: base,
      h1: (textTheme.headlineLarge ?? base).copyWith(
        fontSize: textTheme.headlineLarge?.fontSize ?? 28,
        color: theme.colorScheme.onSurface,
      ),
      h2: (textTheme.headlineMedium ?? base).copyWith(
        fontSize: textTheme.headlineMedium?.fontSize ?? 24,
        color: theme.colorScheme.onSurface,
      ),
      h3: (textTheme.headlineSmall ?? base).copyWith(
        fontSize: textTheme.headlineSmall?.fontSize ?? 20,
        color: theme.colorScheme.onSurface,
      ),
      code: base.copyWith(
        fontFamily: 'monospace',
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
      ),
      blockquote: base.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );

    return Scrollbar(
      child: Markdown(
        data: content,
        padding: const EdgeInsets.all(24),
        selectable: true,
        styleSheet: markdownStyle,
      ),
    );
  }
}
