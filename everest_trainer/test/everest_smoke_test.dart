import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:everest_trainer/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> openHome(WidgetTester tester) async {
    await tester.pumpWidget(const EverestApp());
    // Loading all 16 JSON tickets is asynchronous; wait for the home
    // screen to finish loading before looking for its controls.
    for (var i = 0; i < 60 && find.text('Начать тренировку').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // The home screen contains a repeating animation; do not wait for it to settle.
  }

  testWidgets('Главный экран показывает тренировочные билеты', (tester) async {
    await openHome(tester);

    expect(find.text('🏔️  ЭВЕРЕСТ'), findsOneWidget);
    expect(find.text('Начать тренировку'), findsWidgets);
    expect(find.text('Билет № 1'), findsWidgets);
    expect(find.text('20'), findsWidgets);
  });

  testWidgets('Можно открыть первый билет и увидеть первый вопрос', (tester) async {
    await openHome(tester);

    final startButton = find.widgetWithText(FilledButton, 'Начать тренировку');
    expect(startButton, findsWidgets);
    await tester.ensureVisible(startButton.first);
    await tester.pump();
    await tester.tap(startButton.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Вопрос 1 из 20'), findsOneWidget);
    expect(find.textContaining('В двух одинаковых горшках посеяли по 10 семян'), findsOneWidget);
    expect(find.text('Слушать нежным голосом'), findsOneWidget);
  });
}
