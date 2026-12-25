import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jftsensei_app/widgets/load_view.dart';

void main() {
  late List<String> server;
  late bool offline;
  late int loads;

  Widget app(int tab) => MaterialApp(
        home: Scaffold(
          body: IndexedStack(index: tab, children: [
            LoadView<List<String>>(
              load: () async {
                loads++;
                await Future<void>.delayed(const Duration(milliseconds: 50));
                if (offline) throw Exception('offline');
                return [...server];
              },
              builder: (_, d) => ListView(children: [for (final s in d) Text(s)]),
            ),
            const Text('other tab'),
          ]),
        ),
      );

  setUp(() {
    server = ['Kanji'];
    offline = false;
    loads = 0;
  });

  testWidgets('a set published later appears when its tab is opened again, without a spinner', (t) async {
    await t.pumpWidget(app(0));
    await t.pumpAndSettle();
    server.add('Manual question');
    await t.pumpWidget(app(1));
    await t.pumpAndSettle();
    expect(loads, 1);
    await t.pumpWidget(app(0));
    await t.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Kanji'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 60));
    await t.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Manual question'), findsOneWidget);
    expect(loads, 2);
  });

  testWidgets('returning to the app reloads, and a failed reload keeps the list', (t) async {
    Future<void> leaveAndReturn() async {
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await t.pumpAndSettle(const Duration(milliseconds: 60));
      await t.pump(const Duration(milliseconds: 60));
      await t.pump();
    }

    await t.pumpWidget(app(0));
    await t.pumpAndSettle();
    server.add('Manual question');
    await leaveAndReturn();
    expect(find.text('Manual question'), findsOneWidget);
    offline = true;
    await leaveAndReturn();
    expect(loads, 3);
    expect(find.text('Manual question'), findsOneWidget);
  });
}
