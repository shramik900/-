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

  void checkQuestions(Ticket ticket, int number) {
    expect(ticket.number, number);
    expect(ticket.questions, hasLength(20));
    for (final question in ticket.questions) {
      expect(question.options, hasLength(4));
      expect(question.answer, inInclusiveRange(0, question.options.length - 1));
      expect(question.explanation, isNotEmpty);
    }
  }

  test('ticket 2 has 20 valid questions', () async {
    final ticket = await loadTicket('content/ticket_02.json');
    checkQuestions(ticket, 2);
  });

  test('ticket 3 mixes logic with environmental science', () async {
    final ticket = await loadTicket('content/ticket_03_logic.json');
    checkQuestions(ticket, 3);
    expect(ticket.title, 'Смешанный билет № 3');
    expect(ticket.questions[0].text, contains('стакана'));
    expect(ticket.questions[1].text, contains('не относится'));
    expect(ticket.questions[2].text, contains('воздух занимает место'));
    expect(ticket.questions[3].text, contains('времён года'));
  });

  test('ticket 4 has 20 valid mixed questions', () async {
    final ticket = await loadTicket('content/ticket_04.json');
    checkQuestions(ticket, 4);
    expect(ticket.title, 'Смешанный билет № 4');
    expect(ticket.questions[1].text, contains('Осенью'));
    expect(ticket.questions[3].text, contains('Найди лишнее'));
    expect(ticket.questions[19].text, contains('Сколько всего деревьев'));
  });

  test('ticket 5 has 20 valid mixed questions', () async {
    final ticket = await loadTicket('content/ticket_05.json');
    checkQuestions(ticket, 5);
    expect(ticket.questions[0].text, contains('часть растения'));
    expect(ticket.questions[19].text, contains('осадков'));
  });

  test('ticket 6 has 20 valid mixed questions', () async {
    final ticket = await loadTicket('content/ticket_06.json');
    checkQuestions(ticket, 6);
    expect(ticket.questions[0].text, contains('бабочка'));
    expect(ticket.questions[19].text, contains('следы'));
  });

  test('ticket 7 has 20 valid mixed questions', () async {
    final ticket = await loadTicket('content/ticket_07.json');
    checkQuestions(ticket, 7);
    expect(ticket.questions[0].text, contains('звезда'));
    expect(ticket.questions[19].text, contains('мешков'));
  });

  test('ticket 8 has 20 olympiad-level authored questions', () async {
    final ticket = await loadTicket('content/ticket_08_everest_2025.json');
    checkQuestions(ticket, 8);
    expect(ticket.sourceLabel, contains('Авторская'));
    expect(ticket.questions.map((q) => q.text).join(' '), contains('шарик'));
  });

  test('ticket 9 has 20 olympiad-level authored questions', () async {
    final ticket = await loadTicket('content/ticket_09_archive_style.json');
    checkQuestions(ticket, 9);
    expect(ticket.sourceLabel, contains('Авторская'));
  });

  test('ticket 10 has 20 olympiad-level authored questions', () async {
    final ticket = await loadTicket('content/ticket_10_author_olympiad.json');
    checkQuestions(ticket, 10);
    expect(ticket.sourceLabel, contains('Авторская'));
  });

  test('ticket 11 loads 20 authored olympiad questions', () async {
    final ticket = await loadTicket('content/ticket_11_eto_znayut_vse.json');
    checkQuestions(ticket, 11);
    expect(ticket.sourceLabel, contains('Авторские'));
  });

  test('ticket 12 loads 20 authored olympiad questions', () async {
    final ticket = await loadTicket('content/ticket_12_municipal_olympiad.json');
    checkQuestions(ticket, 12);
    expect(ticket.sourceLabel, contains('Авторские'));
  });

  test('ticket 13 loads 20 authored olympiad questions', () async {
    final ticket = await loadTicket('content/ticket_13_rostkonkurs_style.json');
    checkQuestions(ticket, 13);
    expect(ticket.sourceLabel, contains('Авторские'));
  });
}


  test('ticket 14 has 20 advanced reasoning questions', () async {
    final ticket = await loadTicket('content/ticket_14_everest_reasoning.json');
    checkQuestions(ticket, 14);
    expect(ticket.questions[0].text, contains('опыте'));
  });

  test('ticket 15 has 20 advanced challenge questions', () async {
    final ticket = await loadTicket('content/ticket_15_everest_challenge.json');
    checkQuestions(ticket, 15);
    expect(ticket.questions[4].text, contains('опыт'));
  });
