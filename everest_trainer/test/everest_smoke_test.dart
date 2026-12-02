import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:everest_trainer/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Главный экран открывает первый билет и показывает первый вопрос', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const EverestApp());

    // Дать реальному чтению JSON из rootBundle завершиться, затем прокрутить
    // кадры Flutter. Обычный pump(Duration) сам по себе не ждёт файловый I/O.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 700));
    });
    await tester.pump();

    var loaded = false;
    for (var i = 0; i < 60; i++) {
      if (find.text('Начать тренировку').evaluate().isNotEmpty) {
        loaded = true;
        break;
      }
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(loaded, isTrue, reason: 'Дополнительные билеты должны загрузиться до проверки кнопки');
    expect(find.text('🏔️  ЭВЕРЕСТ'), findsOneWidget);
    expect(find.text('Билет № 1'), findsWidgets);
    expect(find.text('20'), findsWidgets);

    final startButton = find.text('Начать тренировку').first;
    await tester.tap(startButton);
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Вопрос 1 из 20'), findsOneWidget);
    expect(find.textContaining('В двух одинаковых горшках посеяли по 10 семян'), findsOneWidget);
    expect(find.text('Слушать нежным голосом'), findsOneWidget);
  });
}
