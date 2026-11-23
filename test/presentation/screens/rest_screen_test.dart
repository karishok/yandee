import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/monsters/monster_color.dart';
import 'package:yandee/presentation/monsters/monster_art.dart';
import 'package:yandee/presentation/screens/rest_screen.dart';
import 'package:yandee/presentation/widgets/max_width_body.dart';

import '../../support/asset_image_finder.dart';
import '../../support/screen_sizes.dart';

void main() {
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      await tester.pumpWidget(MaterialApp(home: RestScreen(playPhrase: () async {})));
      expect(tester.takeException(), isNull);
      expect(find.text('Пора отдохнуть!'), findsOneWidget);
    });
  }

  testWidgets('the blue monster sleeps with its eyes shut', (tester) async {
    await tester.pumpWidget(MaterialApp(home: RestScreen(playPhrase: () async {})));

    expect(find.text('Пора отдохнуть!'), findsOneWidget);
    final monster = findAssetImage(monsterPictureAsset(MonsterColor.blue, MonsterPicture.chomp));
    expect(monster, findsOneWidget);
    expect(tester.getSize(monster), const Size(200, 200));
  });

  testWidgets('on an iPad the rest screen keeps its content in the middle column', (tester) async {
    useScreenSize(tester, ipad11Screen);
    await tester.pumpWidget(MaterialApp(home: RestScreen(playPhrase: () async {})));
    expect(find.byType(MaxWidthBody), findsOneWidget);
    expect(tester.getCenter(find.text('Пора отдохнуть!')).dx, ipad11Screen.width / 2);
  });
}
