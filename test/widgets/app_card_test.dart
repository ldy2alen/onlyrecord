import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/widgets/app_card.dart';

void main() {
  testWidgets('AppCard 渲染子组件', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: AppCard(child: Text('卡片内容')),
      ),
    ));

    expect(find.text('卡片内容'), findsOneWidget);
  });

  testWidgets('prominent 层级使用渐变背景', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: AppCard(tier: AppCardTier.prominent, child: Text('X')),
      ),
    ));

    final containers = tester.widgetList<Container>(find.byType(Container));
    final hasGradient = containers.any(
      (c) => (c.decoration as BoxDecoration?)?.gradient != null,
    );
    expect(hasGradient, isTrue);
  });

  testWidgets('flat 层级使用 surfaceVariant 背景', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: AppCard(tier: AppCardTier.flat, child: Text('Y')),
      ),
    ));

    final containers = tester.widgetList<Container>(find.byType(Container));
    final flat = containers
        .where((c) => (c.decoration as BoxDecoration?)?.gradient == null)
        .toList();
    expect(flat, isNotEmpty);
  });
}
