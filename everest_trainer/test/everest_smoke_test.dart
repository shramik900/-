import 'package:flutter_test/flutter_test.dart';
import 'package:everest_trainer/main.dart';

void main() {
  testWidgets('Главный экран тренажёра отображается', (tester) async {
    await tester.pumpWidget(const EverestApp());
    expect(find.text('🏔️  ЭВЕРЕСТ'), findsOneWidget);
    expect(find.text('Начать тренировку'), findsOneWidget);
    expect(find.text('Билет № 1'), findsWidgets);
    expect(find.text('Билет № 2'), findsOneWidget);
    expect(find.text('Билет № 3'), findsOneWidget);
  });

  testWidgets('Можно выбрать второй билет и открыть его вопросы', (tester) async {
    await tester.pumpWidget(const EverestApp());
    await tester.tap(find.text('Билет № 2').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Начать тренировку'));
    await tester.pumpAndSettle();
    expect(find.text('Билет № 2'), findsOneWidget);
    expect(find.text('Вопрос 1 из 20'), findsOneWidget);
    expect(find.text('Как называется оболочка Земли, в которой находятся все живые организмы?'), findsOneWidget);
  });
}
