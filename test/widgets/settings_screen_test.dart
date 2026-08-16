import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/screens/settings_screen.dart';

void main() {
  testWidgets('设置页显示版本号与备份/导出入口', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: SettingsScreen(versionText: '1.0.0'),
    ));

    expect(find.text('设置'), findsOneWidget);
    expect(find.text('版本 1.0.0'), findsOneWidget);
    expect(find.text('备份与恢复'), findsOneWidget);
    expect(find.text('导出 CSV'), findsOneWidget);
  });
}
