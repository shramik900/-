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
    expect(ticket.title, isNotEmpty);
    expect(ticket.questions, hasLength(20));
    for (final question in ticket.questions) {
      expect(question.text, isNotEmpty);
      expect(question.options, hasLength(4));
      expect(question.options.toSet(), hasLength(4));
      expect(question.correctIndices, isNotEmpty);
      for (final answer in question.correctIndices) {
        expect(answer, inInclusiveRange(0, question.options.length - 1));
      }
      if (question.taskType == 'multi_select') expect(question.correctIndices.length, greaterThan(1));
      if (question.taskType == 'ordering') {
        expect(question.answerOrder, hasLength(question.options.length));
        expect(question.answerOrder.toSet(), hasLength(question.options.length));
        for (final item in question.answerOrder) {
          expect(item, inInclusiveRange(0, question.options.length - 1));
        }
      }
      expect(question.explanation, isNotEmpty);
    }
  }

  final assets = <int, String>{
    2: 'content/ticket_02.json',
    3: 'content/ticket_03_logic.json',
    4: 'content/ticket_04.json',
    5: 'content/ticket_05.json',
    6: 'content/ticket_06.json',
    7: 'content/ticket_07.json',
    8: 'content/ticket_08_everest_2025.json',
    9: 'content/ticket_09_archive_style.json',
    10: 'content/ticket_10_author_olympiad.json',
    11: 'content/ticket_11_eto_znayut_vse.json',
    12: 'content/ticket_12_municipal_olympiad.json',
    13: 'content/ticket_13_rostkonkurs_style.json',
    14: 'content/ticket_14_everest_reasoning.json',
    15: 'content/ticket_15_everest_challenge.json',
    16: 'content/ticket_16_everest_variant_a.json',
    17: 'content/ticket_17_everest_variant_b.json',
  };

  for (final entry in assets.entries) {
    test('ticket ${entry.key} contains 20 valid authored questions', () async {
      final ticket = await loadTicket(entry.value);
      checkQuestions(ticket, entry.key);
      expect(ticket.sourceLabel, isNotEmpty);
    });
  }
}
