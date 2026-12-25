import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jftsensei_app/models.dart';
import 'package:jftsensei_app/screens/sets_page.dart';
import 'package:jftsensei_app/widgets/exam_icon.dart';
import 'package:jftsensei_app/widgets/set_card.dart';

void main() {
  const loose = SetRowData(title: 'loose');
  const exam = SetRowData(title: 'a', group: 'folder', kind: SetKind.exam);

  test('loose sets come first and PDFs are left out', () {
    const pdf = SetRowData(title: 'doc', kind: SetKind.pdf);
    expect(groupRows(const [pdf, exam, loose]).keys, [null, 'folder']);
  });

  test("a free category's PDF stays out of the Learning Material tile", () {
    expect(PdfDoc.fromJson({'id': 1, 'category': 'KAIGO'}).kinds, isEmpty);
    expect(PdfDoc.fromJson({'id': 1}).kinds, ['learning']);
  });

  testWidgets('Learning Material opens a page listing the PDFs', (t) async {
    var opened = 0;
    final pdf = SetRowData(title: 'doc', kind: SetKind.pdf, onTap: () => opened++);
    await t.pumpWidget(MaterialApp(home: SetsPage(title: 'KAIGO', rows: [pdf, exam, loose])));
    expect(find.text('doc'), findsNothing);
    await t.tap(find.text('Learning Material'));
    await t.pumpAndSettle();
    await t.tap(find.text('doc'));
    expect(opened, 1);
  });

  testWidgets('exams are listed under their folder like other sets, a locked one without a tap', (t) async {
    var opened = 0;
    final free = SetRowData(title: 'free exam', group: 'other', kind: SetKind.exam, onTap: () => opened++);
    await t.pumpWidget(MaterialApp(home: SetsPage(title: 'KAIGO', rows: [exam, free, loose])));
    expect(find.text('loose'), findsOneWidget);
    expect(find.text('Exam'), findsNothing); // no tile to go through
    expect(find.byType(ExamIcon), findsNWidgets(2));
    await t.tap(find.text('a'));
    expect(opened, 0);
    await t.tap(find.text('free exam'));
    expect(opened, 1);
    await t.tap(find.text('folder'));
    await t.pumpAndSettle();
    expect(find.text('a'), findsNothing); // folder collapsed
    expect(find.text('free exam'), findsOneWidget);
  });

  testWidgets('a card with only PDFs opens a page with the Learning Material tile', (t) async {
    final pdf = SetRowData(title: 'doc', kind: SetKind.pdf, onTap: () {});
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SetCard(heading: 'KAIGO', rows: [pdf]))));
    await t.tap(find.text('View PDFs'));
    await t.pumpAndSettle();
    expect(find.text('Learning Material'), findsOneWidget);
  });
}
