import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:everest_trainer/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Ticket> loadTicket(String asset) async {
    final json = jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>;
    return Ticket.fromJson(json);
  }

  test('ticket 2 has 20 valid questions', () async {
    final ticket = await loadTicket('content/ticket_02.json');
    expect(ticket.number, 2);
    expect(ticket.questions, hasLength(20));
    for (final question in ticket.questions) {
      expect(question.options, hasLength(4));
      expect(question.answer, inInclusiveRange(0, question.options.length - 1));
      expect(question.explanation, isNotEmpty);
    }
  });

  test('ticket 3 mixes logic with environmental science', () async {
    final ticket = await loadTicket('content/ticket_03_logic.json');
    expect(ticket.number, 3);
    expect(ticket.questions, hasLength(20));
    expect(ticket.title, 'Смешанный билет № 3');
    for (final question in ticket.questions) {
      expect(question.options, hasLength(4));
      expect(question.answer, inInclusiveRange(0, question.options.length - 1));
      expect(question.explanation, isNotEmpty);
    }
    expect(ticket.questions[0].text, contains('стакана'));
    expect(ticket.questions[1].text, contains('не относится'));
    expect(ticket.questions[2].text, contains('воздух занимает место'));
    expect(ticket.questions[3].text, contains('времён года'));
  });
  
  test('ticket 4 has 20 valid mixed questions', () async {
    final ticket = await loadTicket('content/ticket_04.json');
    expect(ticket.number, 4);
    expect(ticket.questions, hasLength(20));
    expect(ticket.title, 'Смешанный билет № 4');
    for (final question in ticket.questions) {
      expect(question.options, hasLength(4));
      expect(question.answer, inInclusiveRange(0, question.options.length - 1));
      expect(question.explanation, isNotEmpty);
    }
    expect(ticket.questions[1].text, contains('Осенью'));
    expect(ticket.questions[3].text, contains('Найди лишнее'));
    expect(ticket.questions[19].text, contains('Сколько всего деревьев'));
  });
}
