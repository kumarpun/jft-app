import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jftsensei_app/screens/packages_tab.dart';
import 'package:jftsensei_app/screens/pdf_screen.dart';
import 'package:jftsensei_app/state/auth_controller.dart';

void main() {
  // The PDF list the server sends for a package not bought yet has no url.
  Future<void> open(WidgetTester t, Map<String, dynamic> extra) async {
    final client = MockClient((r) async => http.Response(
        jsonEncode(r.url.path.endsWith('/packages')
            ? {
                'packages': [
                  {
                    'id': 1, 'name': 'JFT FULL SET', 'days': 7, 'price': 500,
                    'tests': [{'id': 2, 'title': 'set 01', 'formUrl': 'https://forms.gle/x', 'questionCount': 0}],
                    ...extra,
                  }
                ]
              }
            : {'tests': []}),
        200));
    final auth = http.runWithClient(AuthController.new, () => client);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: PackagesTab(auth: auth, onChanged: () {}))));
    await t.pumpAndSettle();
    expect(find.text('1 set'), findsOneWidget); // PDFs don't count as sets
    await t.ensureVisible(find.text('View sets'));
    await t.pumpAndSettle();
    await t.tap(find.text('View sets'));
    await t.pumpAndSettle();
    expect(find.text('set 01'), findsOneWidget);
  }

  testWidgets("a package on sale lists its PDFs locked under Learning Material", (t) async {
    await open(t, {'pdfs': [{'id': 9, 'title': 'Grammar', 'size': 2048}]});
    await t.tap(find.text('Learning Material'));
    await t.pumpAndSettle();
    expect(find.text('Grammar'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    await t.tap(find.text('Grammar'));
    await t.pumpAndSettle();
    expect(find.byType(PdfScreen), findsNothing);
  });

  testWidgets('no Learning Material without PDFs, or from a server that does not send them yet', (t) async {
    await open(t, const {});
    expect(find.text('Learning Material'), findsNothing);
  });
}
