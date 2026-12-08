import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/presentation/widgets/max_width_body.dart';

import '../../support/screen_sizes.dart';

const _child = ValueKey('child');

Future<void> _pump(WidgetTester tester) => tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: MaxWidthBody(child: SizedBox.expand(key: _child))),
    ));

void main() {
  testWidgets('on a phone the child takes the whole width', (tester) async {
    useScreenSize(tester, phoneScreen);
    await _pump(tester);
    expect(tester.getSize(find.byKey(_child)).width, phoneScreen.width);
  });

  testWidgets('on a tablet the child is 560 pt wide, in the middle', (tester) async {
    useScreenSize(tester, ipad11Screen);
    await _pump(tester);
    expect(tester.getSize(find.byKey(_child)).width, 560);
    expect(tester.getTopLeft(find.byKey(_child)).dx, (ipad11Screen.width - 560) / 2);
  });

  testWidgets('the child keeps the full height', (tester) async {
    useScreenSize(tester, ipad11Screen);
    await _pump(tester);
    expect(tester.getSize(find.byKey(_child)).height, ipad11Screen.height);
  });
}
