import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Describes every Flex whose children are wider/taller than itself.
List<String> findOverflows(WidgetTester t) {
  final out = <String>[];
  for (final e in find.byWidgetPredicate((w) => w is Flex).evaluate()) {
    final r = e.renderObject;
    if (r is! RenderFlex || !r.hasSize) continue;
    final horiz = r.direction == Axis.horizontal;
    var total = 0.0;
    var child = r.firstChild;
    while (child != null) {
      if (child.hasSize) total += horiz ? child.size.width : child.size.height;
      child = r.childAfter(child);
    }
    final avail = horiz ? r.size.width : r.size.height;
    if (total - avail > 0.5) {
      final texts = <String>[];
      e.visitChildElements((c) => c.visitChildElements((_) {}));
      for (final x
          in find
              .descendant(
                of: find.byElementPredicate((el) => el == e),
                matching: find.byType(RichText),
              )
              .evaluate()) {
        texts.add((x.widget as RichText).text.toPlainText());
      }
      final chain = <String>[];
      e.visitAncestorElements((a) {
        if (chain.length < 6) chain.add(a.widget.runtimeType.toString());
        return chain.length < 6;
      });
      out.add(
        '${e.widget.runtimeType} over by ${(total - avail).toStringAsFixed(1)} '
        '${e.widget.toStringShort()} in ${chain.join(' < ')} texts=$texts',
      );
    }
  }
  return out;
}
