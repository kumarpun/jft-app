import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jftsensei_app/screens/my_packages_tab.dart';
import 'package:jftsensei_app/state/auth_controller.dart';

void main() {
  Future<void> open(WidgetTester t, String? title, List<String> categories) async {
    final client = MockClient((r) async => http.Response(
        jsonEncode({
          'purchases': [
            {
              'id': 1, 'packageId': 2, 'name': 'Manual question', 'title': title, 'days': 5, 'status': 'active', 'secondsLeft': 9000,
              'tests': [for (final (i, c) in categories.indexed) {'id': i, 'title': 'set $i', 'category': c, 'questionCount': 1}],
            }
          ]
        }),
        200));
    final auth = http.runWithClient(AuthController.new, () => client);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: MyPackagesTab(auth: auth, onChanged: () {}))));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets("a renamed category's package shows the new name, not the package's old one", (t) async {
    await open(t, 'NEPALI KAIGO', ['5 days']);
    expect(find.text('NEPALI KAIGO'), findsOneWidget);
    expect(find.text('Manual question'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a package of several categories keeps its own name under the heading', (t) async {
    await open(t, null, ['A', 'B']);
    expect(find.text('A · B'), findsOneWidget);
    expect(find.text('Manual question'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
