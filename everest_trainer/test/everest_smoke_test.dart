import 'package:flutter_test/flutter_test.dart';
import 'package:everest_trainer/main.dart';

void main() {
  testWidgets('Главный экран тренажёра отображается', (tester) async {
    await tester.pumpWidget(const EverestApp());
    expect(find.text('🏔️  ЭВЕРЕСТ'), findsOneWidget);
    expect(find.text('Начать тренировку'), findsOneWidget);
  });
}
