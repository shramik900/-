import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:everest_trainer/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
    expect(find.text('Эверест 2025 — оригинальный вариант, 3 класс'), findsWidgets);
    expect(find.text('18'), findsWidgets);

    final startButton = find.text('Начать тренировку').first;
    await tester.tap(startButton);
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Вопрос 1 из 18'), findsOneWidget);
    expect(find.textContaining('Как называется самая необходимая для жизни человека звезда?'), findsOneWidget);
    expect(find.text('Слушать нежным голосом'), findsOneWidget);
  });

  testWidgets('Билет 1 содержит задания из PDF и четыре интерактивных ребуса', (tester) async {
    late Map<String, dynamic> data;
    await tester.runAsync(() async {
      data = jsonDecode(await rootBundle.loadString('content/ticket_01_everest_2025.json')) as Map<String, dynamic>;
    });
    final ticket = Ticket.fromJson(data);
    expect(ticket.number, 1);
    expect(ticket.questions.length, 18);
    expect(ticket.questions.first.text, contains('самая необходимая для жизни человека звезда'));
    expect(ticket.questions.where((q) => q.taskType == 'rebus').length, 4);
    expect(ticket.questions.where((q) => q.taskType == 'rebus').first.puzzleAnswer, 'СОЛНЦЕ');
    expect(ticket.questions.any((q) => q.sourceLabel.contains('Оригинальное задание PDF')), isTrue);
  });

  testWidgets('Ребус собирается из фрагментов и проверяется как ответ', (tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final question = Question(
      'Собери слово по фрагментам',
      const [],
      0,
      'СОЛНЦЕ',
      taskType: 'rebus',
      puzzleItems: const ['☀️ СОЛ', 'Н', 'ЦЕ'],
      puzzleValues: const ['СОЛ', 'Н', 'ЦЕ'],
      puzzleAnswer: 'СОЛНЦЕ',
    );
    final ticket = Ticket(number: 99, title: 'Проверка ребуса', sourceLabel: 'Тест', questions: [question]);
    await tester.pumpWidget(MaterialApp(home: QuizPage(ticket: ticket)));
    await tester.tap(find.text('☀️ СОЛ'));
    await tester.tap(find.text('Н'));
    await tester.tap(find.text('ЦЕ'));
    await tester.pump();
    await tester.tap(find.text('Ответить'));
    await tester.pump();
    expect(find.text('Верно! Молодец!'), findsOneWidget);
  });
}
