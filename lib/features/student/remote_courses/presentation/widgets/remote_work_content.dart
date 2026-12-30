import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../domain/remote_course.dart';

class RemoteWorkContent extends StatelessWidget {
  const RemoteWorkContent(this.text, this.format, {super.key});

  final String text;
  final WorkTextFormat? format;

  @override
  Widget build(BuildContext context) {
    final markdownFree = text.isEmpty ? '—' : text;
    if (format == WorkTextFormat.code) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SelectableText(
          markdownFree,
          style: const TextStyle(fontFamily: 'monospace'),
        ),
      );
    }
    if (format != WorkTextFormat.math &&
        format != WorkTextFormat.chemistry &&
        format != WorkTextFormat.physics) {
      return SelectableText(markdownFree);
    }

    final pattern = RegExp(
      r'(?<!\\)\$\$([\s\S]+?)(?<!\\)\$\$|(?<![\\$])\$([^\n$]+?)(?<!\\)\$(?!\$)',
    );
    final matches = pattern.allMatches(text).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (matches.isEmpty)
          _Formula(markdownFree, display: true)
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final blocks = <Widget>[];
              var inline = <InlineSpan>[];
              var offset = 0;
              void addText(String value) {
                if (value.isNotEmpty) inline.add(TextSpan(text: value));
              }

              void flush() {
                if (inline.isEmpty) return;
                blocks.add(Text.rich(TextSpan(children: inline)));
                inline = [];
              }

              for (final match in matches) {
                addText(text.substring(offset, match.start));
                if (match[1] case final display?) {
                  flush();
                  blocks.add(_Formula(display, display: true));
                } else {
                  inline.add(
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth,
                        ),
                        child: _Formula(match[2]!, display: false),
                      ),
                    ),
                  );
                }
                offset = match.end;
              }
              addText(text.substring(offset));
              flush();
              return SelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: blocks,
                ),
              );
            },
          ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: IconButton(
            tooltip: MaterialLocalizations.of(context).copyButtonLabel,
            onPressed: () => Clipboard.setData(ClipboardData(text: text)),
            icon: const Icon(Icons.copy_outlined),
          ),
        ),
      ],
    );
  }
}

class _Formula extends StatelessWidget {
  const _Formula(this.source, {required this.display});
  final String source;
  final bool display;

  @override
  Widget build(BuildContext context) {
    final fallback = Text(source);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: RegExp(r'\\(?:ce|pu)\b').hasMatch(source)
          ? fallback
          : Math.tex(
              source,
              mathStyle: display ? MathStyle.display : MathStyle.text,
              onErrorFallback: (_) => fallback,
            ),
    );
  }
}
