// 講義・コース・お知らせのタイルを長押しして出る操作シートが、ListTile の背景警告を出さずに開き、各操作が呼ばれること。
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/widgets/tile_actions_sheet.dart';

Widget _app(VoidCallback onEdit, VoidCallback onDelete, VoidCallback onToggle) => MaterialApp(
      locale: const Locale('ja'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showTileActionsSheet(
              context: context,
              title: '講義',
              onEdit: onEdit,
              onDelete: onDelete,
              onToggleComplete: onToggle,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('シートを開いても、ListTile の背景が隠れる警告は出ない', (tester) async {
    await tester.pumpWidget(_app(() {}, () {}, () {}));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('編集・削除・完了を押すと、シートが閉じて、それぞれが呼ばれる', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(_app(() => calls.add('edit'), () => calls.add('delete'), () => calls.add('toggle')));
    for (final icon in [Icons.edit_outlined, Icons.delete_outline, Icons.check_circle_outline]) {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(icon));
      await tester.pumpAndSettle();
    }
    expect(calls, ['edit', 'delete', 'toggle']);
    expect(find.byType(ListTile), findsNothing);
  });
}
