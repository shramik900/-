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
      expect(question.hint, isNotEmpty);
      expect(question.difficulty, anyOf(['Лёгкий', 'Средний', 'Олимпиадный']));
      if (question.visualType.isNotEmpty) expect(question.visualType, anyOf(['map_legend', 'world_map', 'russia_tatarstan', 'air_experiment', 'plant_parts', 'weather_tools', 'food_chain', 'seed_dispersal', 'space_objects', 'compass', 'water_cycle']));
      if (question.taskType == 'matching' || question.pairs.isNotEmpty) {
        expect(question.pairs.length, greaterThanOrEqualTo(2));
        expect(question.pairs.map((p) => p.left).toSet().length, question.pairs.length);
        expect(question.pairs.map((p) => p.right).toSet().length, question.pairs.length);
        if (question.rightOrder.isNotEmpty) {
          expect(question.rightOrder, hasLength(question.pairs.length));
          expect(question.rightOrder.toSet(), hasLength(question.pairs.length));
          for (final item in question.rightOrder) {
            expect(item, inInclusiveRange(0, question.pairs.length - 1));
          }
        }
        for (final pair in question.pairs) {
          expect(pair.left, isNotEmpty);
          expect(pair.right, isNotEmpty);
        }
      } else {
        if (question.taskType == 'ordering') {
          expect(question.options.length, inInclusiveRange(2, 6));
          expect(question.options.toSet(), hasLength(question.options.length));
        } else {
          final expectedOptions = question.taskType == 'true_false' ? 2 : 4;
          expect(question.options, hasLength(expectedOptions));
          expect(question.options.toSet(), hasLength(expectedOptions));
        }
        expect(question.correctIndices, isNotEmpty);
        for (final answer in question.correctIndices) {
          expect(answer, inInclusiveRange(0, question.options.length - 1));
        }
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

  test('ticket 2 exercises new task formats', () async {
    final ticket = await loadTicket('content/ticket_02.json');
    expect(ticket.questions.any((q) => q.taskType == 'odd_one_out'), isTrue);
    expect(ticket.questions.any((q) => q.taskType == 'true_false' && q.options.length == 2), isTrue);
    expect(ticket.questions.any((q) => q.taskType == 'who_am_i'), isTrue);
    for (final question in ticket.questions) {
      expect(question.hint, isNotEmpty);
    }
  });

  test('ticket 1 contains 20 valid questions', () {
    expect(questions, hasLength(20));
    for (final question in questions) {
      expect(question.text, isNotEmpty);
      expect(question.options, hasLength(4));
      expect(question.options.toSet(), hasLength(4));
      expect(question.answer, inInclusiveRange(0, 3));
      expect(question.explanation, isNotEmpty);
    }
  });

  test('existing tickets include visual and special task formats', () async {
    final third = await loadTicket('content/ticket_03_logic.json');
    final fourth = await loadTicket('content/ticket_04.json');
    final fourteenth = await loadTicket('content/ticket_14_everest_reasoning.json');
    final fifteenth = await loadTicket('content/ticket_15_everest_challenge.json');
    expect(third.questions.any((q) => q.visualType == 'russia_tatarstan'), isTrue);
    expect(fourth.questions.any((q) => q.visualType == 'map_legend'), isTrue);
    expect(fourteenth.questions.any((q) => q.taskType == 'true_false'), isTrue);
    expect(fifteenth.questions.any((q) => q.taskType == 'who_am_i'), isTrue);
  });

  test('all 17 tickets have unique question texts', () async {
    final seen = <String, String>{};
    for (var index = 0; index < questions.length; index++) {
      final question = questions[index];
      final text = question.text
          .toLowerCase()
          .replaceAll('ё', 'е')
          .replaceAll(RegExp(r'[^а-яa-z0-9]+'), ' ')
          .trim()
          .replaceAll(RegExp(r'\s+'), ' ');
      final location = 'ticket 1, question ${index + 1}';
      expect(seen.containsKey(text), isFalse,
          reason: 'Duplicate question at $location; first seen at ${seen[text]}');
      seen[text] = location;
    }
    for (final entry in assets.entries) {
      final json = jsonDecode(await rootBundle.loadString(entry.value)) as Map<String, dynamic>;
      final questions = json['questions'] as List<dynamic>;
      for (final raw in questions) {
        final question = raw as Map<String, dynamic>;
        final text = (question['text'] as String)
            .toLowerCase()
            .replaceAll('ё', 'е')
            .replaceAll(RegExp(r'[^а-яa-z0-9]+'), ' ')
            .trim()
            .replaceAll(RegExp(r'\s+'), ' ');
        final location = 'ticket ${entry.key}, question ${question['id']}';
        expect(seen.containsKey(text), isFalse,
            reason: 'Duplicate question at $location; first seen at ${seen[text]}');
        seen[text] = location;
      }
    }
  });

}
