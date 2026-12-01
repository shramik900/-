import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:everest_trainer/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Главный экран показывает первый авторский билет', (tester) async {
    await tester.pumpWidget(const EverestApp());
    await tester.pumpAndSettle();

    expect(find.text('🏔️  ЭВЕРЕСТ'), findsOneWidget);
    expect(find.text('Начать тренировку'), findsOneWidget);
    expect(find.text('Билет № 1'), findsWidgets);
    expect(find.text('20 авторских олимпиадных заданий с подсказками и объяснениями.'), findsOneWidget);
  });

  testWidgets('Можно открыть билет и увидеть первый вопрос', (tester) async {
    await tester.pumpWidget(const EverestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Начать тренировку'));
    await tester.pumpAndSettle();

    expect(find.text('Билет № 1'), findsOneWidget);
    expect(find.text('Вопрос 1 из 20'), findsOneWidget);
    expect(find.text('Что из перечисленного относится к неживой природе?'), findsOneWidget);
    expect(find.text('Слушать нежным голосом'), findsOneWidget);
  });
}
