import 'dart:convert';
import 'dart:math' show atan2, cos, sin;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show rootBundle;

void main() => runApp(const EverestApp());

class MatchingPair {
  final String left;
  final String right;
  const MatchingPair(this.left, this.right);
}

class Question {
  final String text;
  final List<String> options;
  final int answer;
  final String explanation;
  final String taskType;
  final String hint;
  final String difficulty;
  final String visualType;
  final String sourceLabel;
  final List<int> answerIndices;
  final List<int> answerOrder;
  final List<MatchingPair> pairs;
  final List<int> rightOrder;
  final List<String> puzzleItems;
  final List<String> puzzleValues;
  final String puzzleAnswer;
  final List<String> logicClues;
  const Question(this.text, this.options, this.answer, this.explanation, {this.taskType = 'single_choice', this.hint = 'Вспомни изученное правило и внимательно сравни варианты.', this.difficulty = 'Средний', this.visualType = '', this.sourceLabel = 'Авторское задание', this.answerIndices = const [], this.answerOrder = const [], this.pairs = const [], this.rightOrder = const [], this.puzzleItems = const [], this.puzzleValues = const [], this.puzzleAnswer = '', this.logicClues = const []});
  List<int> get correctIndices => answerIndices.isEmpty ? [answer] : answerIndices;
}

String _normalizeTaskType(String value) {
  final v = value.trim().toLowerCase().replaceAll('ё', 'е');
  // Старые JSON-файлы содержат несколько вариантов названий одного типа.
  // Приводим их к единому набору, который понимает экран заданий.
  if (v == 'multi_select' || v.contains('несколько правиль') || v.contains('выбери все')) return 'multi_select';
  if (v == 'ordering' || v.contains('поряд') || v.contains('последовательност')) return 'ordering';
  if (v == 'matching' || v.contains('соедини пары') || v.contains('соответствие пар')) return 'matching';
  if (v == 'odd_one_out' || v.contains('лиш')) return 'odd_one_out';
  if (v == 'true_false' || v.contains('верно') || v.contains('неверно')) return 'true_false';
  if (v == 'who_am_i' || v.contains('кто я') || v.contains('угадай по описанию')) return 'who_am_i';
  if (v == 'rebus' || v.contains('ребус')) return 'rebus';
  if (v == 'logic' || v.contains('логик') || v.contains('задача на рассуждение')) return 'logic';
  return 'single_choice';
}

class Ticket {
  final int number;
  final String title;
  final String sourceLabel;
  final List<Question> questions;
  const Ticket({required this.number, required this.title, required this.sourceLabel, required this.questions});

  factory Ticket.fromJson(Map<String, dynamic> json) {
    final rawQuestions = json['questions'] as List<dynamic>;
    final parsed = rawQuestions.map((raw) {
      if (raw is List) {
        return Question(raw[0] as String, List<String>.from(raw[1] as List), raw[2] as int, raw[3] as String);
      }
      final item = raw as Map<String, dynamic>;
      final answers = item['answers'] == null ? <int>[] : List<int>.from(item['answers'] as List);
      return Question(item['text'] as String, List<String>.from(item['options'] as List), (item['answer'] as int?) ?? (answers.isNotEmpty ? answers.first : 0), item['explanation'] as String, taskType: _normalizeTaskType((item['taskType'] as String?) ?? 'single_choice'), hint: (item['hint'] as String?) ?? 'Вспомни изученное правило и внимательно сравни варианты.', difficulty: (item['difficulty'] as String?) ?? 'Средний', visualType: (item['visualType'] as String?) ?? '', sourceLabel: (item['sourceLabel'] as String?) ?? 'Авторское задание', answerIndices: answers, answerOrder: item['answerOrder'] == null ? const [] : List<int>.from(item['answerOrder'] as List), pairs: item['pairs'] == null ? const [] : (item['pairs'] as List).map((pair) => MatchingPair(pair['left'] as String, pair['right'] as String)).toList(), rightOrder: item['rightOrder'] == null ? const [] : List<int>.from(item['rightOrder'] as List), puzzleItems: item['puzzleItems'] == null ? const [] : List<String>.from(item['puzzleItems'] as List), puzzleValues: item['puzzleValues'] == null ? const [] : List<String>.from(item['puzzleValues'] as List), puzzleAnswer: (item['puzzleAnswer'] as String?) ?? '', logicClues: item['logicClues'] == null ? const [] : List<String>.from(item['logicClues'] as List));
    }).toList();
    final source = json['source'] as Map<String, dynamic>?;
    return Ticket(
      number: json['ticket'] as int,
      title: (json['title'] as String?) ?? 'Билет № ${json['ticket']}',
      sourceLabel: (source?['type'] as String?) ?? 'Авторские задания',
      questions: parsed,
    );
  }
}

const questions = <Question>[
  Question("В двух одинаковых горшках посеяли по 10 семян. Первый поливали, второй нет. В первом проросло 8 семян, во втором — 1. Какой вывод лучше всего подтверждается опытом?", ["Вода необходима для прорастания большинства семян","Семена прорастают только в темноте","Все семена всегда прорастают одновременно","Для прорастания нужна только почва"], 0, "В опыте отличалось наличие воды. Результат показывает её важность, но для строгого вывода остальные условия должны быть одинаковыми.", difficulty: 'Лёгкий'),
  Question("В цепи «листья → гусеница → синица → ястреб» резко уменьшилось число синиц. Какое изменение возможно сначала?", ["Гусениц может стать больше","Листья сразу исчезнут","Ястребы начнут есть листья","Гусеницы превратятся в синиц"], 0, "Синицы питаются гусеницами. Если птиц станет меньше, гусениц могут поедать реже.", difficulty: 'Лёгкий'),
  Question("Установи связь между природным материалом, изделием и профессией: глина — кувшин — гончар. Какая последовательность верная?", ["Природный материал → изделие → профессия","Изделие → профессия → природный материал","Профессия → изделие → природный материал","Природный материал → профессия → изделие"], 0, "Глина — природный материал, из неё делают кувшин, а гончар изготавливает керамические изделия.", difficulty: 'Средний'),
  Question("Расположи организмы в правильном порядке пищевых цепей из задания олимпиады. Какая пара цепей составлена верно?", ["Подорожник → гусеница → синица; листья растений → тля → божья коровка → паук → скворец","Синица → гусеница → подорожник; тля → листья → паук → скворец → божья коровка","Гусеница → подорожник → синица; листья → паук → тля → скворец → божья коровка","Подорожник → синица → гусеница; листья → божья коровка → тля → паук → скворец"], 0, "В первой цепи гусеница питается растением, а синица — гусеницами. Во второй тля питается растением, божья коровка — тлёй, паук может ловить насекомых, а скворец питается беспозвоночными.", difficulty: 'Олимпиадный'),
  Question("Путешественник шёл на север, затем повернул налево, а потом ещё раз налево. В каком направлении он идёт теперь?", ["На юг","На восток","На запад","На север"], 0, "От севера налево — запад; ещё один поворот налево — юг.", difficulty: 'Лёгкий'),
  Question("Коля сравнил каменный уголь и торф. Оба образовались из остатков растений. Он считает, что единственное отличие — цвет. Какой ответ научно верен?", ["Не согласен: отличий больше одного","Не согласен: отличие только в цвете","Согласен: отличаются только цветом","Согласен: оба вещества одинаковы"], 0, "Уголь и торф отличаются не только цветом: различаются степень разложения растительных остатков, свойства и теплота сгорания.", difficulty: 'Олимпиадный'),
  Question("У какого растения наиболее вероятны узкие листья с параллельными жилками?", ["Клён","Пшеница","Берёза","Рябина"], 1, "У злаков, например пшеницы, листья обычно узкие, с параллельным жилкованием.", difficulty: 'Средний'),
  Question("В питомнике было 36 саженцев. Четверть высадили в первый ряд, остальные — во второй. Сколько саженцев высадили во второй ряд?", ["9","18","27","32"], 2, "36 ÷ 4 = 9 саженцев в первом ряду; 36 − 9 = 27 во втором.", difficulty: 'Средний'),
  Question("Два одинаковых кубика льда положили на металлическую и деревянную пластины. На металле лёд растаял быстрее. Какое свойство сравнивали?", ["Способность материалов передавать тепло","Цвет пластин","Массу воздуха","Прозрачность льда"], 0, "Металл обычно быстрее передаёт тепло льду, чем дерево.", difficulty: 'Средний'),
  Question("На карте расстояние от школы до озера равно 3 см. Масштаб: 1 см — 2 км. Какое расстояние на местности?", ["3 км","5 км","6 км","9 км"], 2, "3 × 2 = 6 км.", difficulty: 'Средний'),
  Question("В первый день исследователь прошёл 4 км, во второй — в 2 раза больше, а в третий — ещё 3 км. Сколько километров он прошёл всего?", ["11 км","12 км","15 км","18 км"], 2, "Во второй день 4 × 2 = 8 км. Всего 4 + 8 + 3 = 15 км.", difficulty: 'Средний'),
  Question("После вырубки леса на склоне усилился смыв почвы. Какая причина наиболее убедительна?", ["Корни деревьев удерживали почву","Деревья притягивали облака","Листья делали почву солёной","Стволы останавливали вращение Земли"], 0, "Корни укрепляют почву, а лесная подстилка уменьшает воздействие дождевых капель и стока.", difficulty: 'Средний'),
  Question("Выбери правильную последовательность круговорота воды.", ["Облака → испарение → осадки","Испарение → образование облаков → осадки","Осадки → облака → испарение","Испарение → осадки → образование облаков"], 1, "Вода испаряется, пар охлаждается и образует облака, затем выпадают осадки.", difficulty: 'Средний'),
  Question("Какой набор состоит только из полезных ископаемых?", ["Гранит, глина, каменная соль","Дерево, торф, перо","Вода, облако, песня","Лист, нефть, гриб"], 0, "Гранит, глина и каменная соль — природные минеральные ресурсы.", difficulty: 'Средний'),
  Question("Почему у утки вода скатывается с перьев?", ["Перья смазаны жирным секретом и имеют особое строение","Перья сделаны из металла","Утка не касается воды","Вода не смачивает живые организмы"], 0, "Жировая смазка помогает воде скатываться, а оперение сохраняет воздушную прослойку.", difficulty: 'Олимпиадный'),
  Question("За пять дней выпало 2, 0, 4, 3 и 1 мм осадков. Сколько осадков выпало всего?", ["8 мм","9 мм","10 мм","11 мм"], 2, "2 + 0 + 4 + 3 + 1 = 10 мм.", difficulty: 'Олимпиадный'),
  Question("Почему зимой хвойные деревья обычно меньше теряют воду через листья, чем многие широколиственные?", ["Их узкие хвоинки имеют небольшую площадь поверхности и плотное покрытие","Хвоинки совсем не испаряют воду","Хвойные деревья не дышат","Снег питает хвою готовой водой круглый год"], 0, "Узкая форма и защитное покрытие хвоинок уменьшают потерю воды.", difficulty: 'Олимпиадный'),
  Question("Составь название птицы из частей слов «ЛАСКА» и «ЧТО». Какую птицу можно получить?", ["Ласточка","Сорока","Синица","Скворец"], 0, "Из букв двух слов можно составить название «ласточка»: Л, А, С, Т, О, Ч, К, А.", difficulty: 'Олимпиадный'),
  Question("Утром небо было ясным. Можно ли на этом основании утверждать, что весь день будет без дождя?", ["Да, погода не меняется","Нет, облачность и погода могут измениться","Да, если утром светило Солнце","Нет, дождь бывает только утром"], 1, "Одно наблюдение не позволяет точно предсказать погоду на весь день.", difficulty: 'Олимпиадный'),
  Question("На схеме пищевой сети стрелки идут от пищи к тому, кто её ест. Растения — узел 1; мышь и олень питаются растениями; сова ест мышей; волк может питаться мышами и оленями. Как распределить узлы 2–5, если стрелки: 1→2, 1→3, 2→4, 2→5, 3→5?", ["2 — мышь, 3 — олень, 4 — сова, 5 — волк","2 — олень, 3 — мышь, 4 — волк, 5 — сова","2 — сова, 3 — волк, 4 — мышь, 5 — олень","2 — мышь, 3 — сова, 4 — олень, 5 — волк"], 0, "Мышь и олень питаются растениями. Сова получает пищу от мыши, а волк может питаться и мышами, и оленями.", difficulty: 'Олимпиадный')
];

class TicketResult { final int score; final int total; final int stars; final List<String> mistakes; const TicketResult(this.score,this.total,this.stars,this.mistakes); }

class EverestApp extends StatelessWidget {
  const EverestApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Эверест — тренажёр',
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2878D0), brightness: Brightness.light), scaffoldBackgroundColor: const Color(0xFFF4F8FF), fontFamily: 'Roboto'),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int best = 0;
  Map<int, Map<String, dynamic>> ticketResults = {};
  bool loading = true;
  String? loadError;
  final List<Ticket> tickets = [
    const Ticket(number: 1, title: 'Билет № 1', sourceLabel: 'Авторские задания', questions: questions),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final first = jsonDecode(await rootBundle.loadString('content/ticket_01_everest_2025.json')) as Map<String, dynamic>;
      final second = jsonDecode(await rootBundle.loadString('content/ticket_02.json')) as Map<String, dynamic>;
      final third = jsonDecode(await rootBundle.loadString('content/ticket_03_logic.json')) as Map<String, dynamic>;
      final fourth = jsonDecode(await rootBundle.loadString('content/ticket_04.json')) as Map<String, dynamic>;
      final fifth = jsonDecode(await rootBundle.loadString('content/ticket_05.json')) as Map<String, dynamic>;
      final sixth = jsonDecode(await rootBundle.loadString('content/ticket_06.json')) as Map<String, dynamic>;
      final seventh = jsonDecode(await rootBundle.loadString('content/ticket_07.json')) as Map<String, dynamic>;
      final eighth = jsonDecode(await rootBundle.loadString('content/ticket_08_everest_2025.json')) as Map<String, dynamic>;
      final ninth = jsonDecode(await rootBundle.loadString('content/ticket_09_archive_style.json')) as Map<String, dynamic>;
      final tenth = jsonDecode(await rootBundle.loadString('content/ticket_10_author_olympiad.json')) as Map<String, dynamic>;
      final t11 = jsonDecode(await rootBundle.loadString('content/ticket_11_eto_znayut_vse.json')) as Map<String, dynamic>;
      final t12 = jsonDecode(await rootBundle.loadString('content/ticket_12_municipal_olympiad.json')) as Map<String, dynamic>;
      final t13 = jsonDecode(await rootBundle.loadString('content/ticket_13_rostkonkurs_style.json')) as Map<String, dynamic>;
      final t14 = jsonDecode(await rootBundle.loadString('content/ticket_14_everest_reasoning.json')) as Map<String, dynamic>;
      final t15 = jsonDecode(await rootBundle.loadString('content/ticket_15_everest_challenge.json')) as Map<String, dynamic>;
      final t16 = jsonDecode(await rootBundle.loadString('content/ticket_16_everest_variant_a.json')) as Map<String, dynamic>;
      final t17 = jsonDecode(await rootBundle.loadString('content/ticket_17_everest_variant_b.json')) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          best = prefs.getInt('best_score') ?? 0;
          final saved = prefs.getString('ticket_results');
          if (saved != null) { final data = jsonDecode(saved) as Map<String, dynamic>; ticketResults = data.map((k,v) => MapEntry(int.parse(k), Map<String,dynamic>.from(v as Map))); }
          tickets[0] = Ticket.fromJson(first);
          tickets.add(Ticket.fromJson(second));
          tickets.add(Ticket.fromJson(third));
          tickets.add(Ticket.fromJson(fourth));
          tickets.add(Ticket.fromJson(fifth));
          tickets.add(Ticket.fromJson(sixth));
          tickets.add(Ticket.fromJson(seventh));
          tickets.add(Ticket.fromJson(eighth));
          tickets.add(Ticket.fromJson(ninth));
          tickets.add(Ticket.fromJson(tenth));
          tickets.add(Ticket.fromJson(t11));
          tickets.add(Ticket.fromJson(t12));
          tickets.add(Ticket.fromJson(t13));
          tickets.add(Ticket.fromJson(t14));
          tickets.add(Ticket.fromJson(t15));
          tickets.add(Ticket.fromJson(t16));
          tickets.add(Ticket.fromJson(t17));
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() {
        best = prefs.getInt('best_score') ?? 0;
        loading = false;
        loadError = 'Не удалось загрузить дополнительные билеты.';
      });
    }
  }

  Future<void> _start(Ticket ticket) async {
    final result = await Navigator.push<TicketResult>(context, MaterialPageRoute(builder: (_) => QuizPage(ticket: ticket)));
    if (result == null) return;
    final p = await SharedPreferences.getInstance();
    if (ticket.number < 0) {
      final stillWrong = result.mistakes.toSet();
      for (final entry in ticketResults.entries) {
        final saved = (entry.value['mistakes'] as List? ?? const []).map((e) => e.toString()).where(stillWrong.contains).toList();
        entry.value['mistakes'] = saved;
        entry.value['lastMistakes'] = saved.length;
      }
      await p.setString('ticket_results', jsonEncode(ticketResults.map((k,v) => MapEntry(k.toString(),v))));
      if (mounted) setState(() {});
      return;
    }
    final old = ticketResults[ticket.number];
    final oldStars = old?['stars'] as int? ?? 0;
    ticketResults[ticket.number] = {'score': result.score, 'total': result.total, 'stars': oldStars > result.stars ? oldStars : result.stars, 'lastMistakes': result.mistakes.length, 'mistakes': result.mistakes, 'attempts': (old?['attempts'] as int? ?? 0) + 1};
    final newBest = result.score > best ? result.score : best;
    await p.setInt('best_score', newBest);
    await p.setString('ticket_results', jsonEncode(ticketResults.map((k,v) => MapEntry(k.toString(),v))));
    if (mounted) setState(() => best = newBest);
  }
  void _openReport() => Navigator.push(context, MaterialPageRoute(builder: (_) => ProgressReportPage(tickets: tickets, results: ticketResults)));

  Future<void> _openSettings() async {
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Сбросить счётчики?'),
      content: const Text('Будут удалены сохранённые баллы, ошибки, звёзды и число попыток по всем билетам. Сами билеты и вопросы останутся.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Отмена')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Сбросить')),
      ],
    ));
    if (confirmed != true) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('ticket_results');
    await prefs.remove('best_score');
    if (mounted) setState(() { ticketResults.clear(); best = 0; });
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Счётчики и результаты обнулены.')));
  }

  Future<void> _startMistakeReview() async {
    final wrongTexts = ticketResults.values.expand((r) => (r['mistakes'] as List? ?? const []).map((e) => e.toString())).toSet();
    final wrongQuestions = tickets.expand((t) => t.questions).where((q) => wrongTexts.contains(q.text)).toList();
    if (wrongQuestions.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Пока нет сохранённых ошибок. Сначала пройди билет.')));
      return;
    }
    await _start(Ticket(number: -1, title: 'Повторение ошибок', sourceLabel: 'Повторение', questions: wrongQuestions));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(22), children: [
      const SizedBox(height: 18),
      Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1769C2), Color(0xFF54A8F5)]), borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: Colors.blue.withValues(alpha: .22), blurRadius: 22, offset: const Offset(0, 10))]), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('🏔️  ЭВЕРЕСТ', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 2)),
        SizedBox(height: 16),
        Text('Покоряй вершины знаний!', style: TextStyle(color: Colors.white, fontSize: 27, height: 1.15, fontWeight: FontWeight.w900)),
        SizedBox(height: 8),
        Text('Тренажёр по окружающему миру • 3 класс', style: TextStyle(color: Colors.white, fontSize: 14)),
      ])),
      const SizedBox(height: 22),
      Row(children: [
        Expanded(child: _stat('${tickets.length}', 'билета')),
        const SizedBox(width: 12),
        Expanded(child: _stat('$best', 'лучший результат')),
      ]),
      const SizedBox(height: 16),
      SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _openReport, icon: const Icon(Icons.assessment_outlined), label: const Text('Мой отчёт и прогресс'))),
      const SizedBox(height: 8),
      SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _openSettings, icon: const Icon(Icons.settings_outlined), label: const Text('Настройки и сброс счётчиков'))),
      const SizedBox(height: 8),
      SizedBox(width: double.infinity, child: FilledButton.tonalIcon(onPressed: _startMistakeReview, icon: const Icon(Icons.replay_circle_filled), label: const Text('Повторить вопросы с ошибками'))),
      const SizedBox(height: 22),
      const Text('Выбери тренировку', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF17365D))),
      const SizedBox(height: 12),
      if (loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
      if (loadError != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(loadError!, style: const TextStyle(color: Colors.red))),
      ...tickets.map(_ticketCard),
      const SizedBox(height: 18),
      const Text('В первом билете — задания из исходного PDF «Эверест» 2025 года и отдельно отмеченные интерактивные адаптации. Остальные билеты содержат авторские тренировочные задания.', style: TextStyle(color: Color(0xFF718096), fontSize: 12, height: 1.4)),
    ])),
  );

  Widget _ticketCard(Ticket ticket) => Card(
    elevation: 0,
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: Color(0xFFE1EBF7))),
    child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.menu_book_rounded, color: Color(0xFF2878D0), size: 28),
        const SizedBox(width: 10),
        Expanded(child: Text(ticket.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
        Text('${ticket.questions.length}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF2878D0))),
      ]),
      const SizedBox(height: 8),
      if (ticketResults[ticket.number] != null) ...[
        Text('★' * (ticketResults[ticket.number]!['stars'] as int), style: const TextStyle(color: Color(0xFFFFB300), fontSize: 20, letterSpacing: 2)),
        Text('Правильно: ${ticketResults[ticket.number]!['score']} / ${ticketResults[ticket.number]!['total']}  •  Ошибок: ${ticketResults[ticket.number]!['lastMistakes']}', style: const TextStyle(color: Color(0xFF2878D0), fontSize: 13, fontWeight: FontWeight.w800)),
        Text('Попыток: ${ticketResults[ticket.number]!['attempts']}', style: const TextStyle(color: Color(0xFF718096), fontSize: 12)),
        const SizedBox(height: 8),
      ] else ...[
        Text('Правильно: — / ${ticket.questions.length}  •  Ошибок: 0  •  Попыток: 0', style: TextStyle(color: Color(0xFF718096), fontSize: 12)),
        const SizedBox(height: 8),
      ],
      const Text('Знания об окружающем мире и логические задания вперемешку.', style: TextStyle(color: Color(0xFF5C6E82), height: 1.4)),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => _start(ticket), icon: const Icon(Icons.play_arrow_rounded), label: const Text('Начать тренировку'), style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15), textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
    ])),
  );

  Widget _stat(String value, String label) => Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE1EBF7))), child: Column(children: [Text(value, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: Color(0xFF2878D0))), const SizedBox(height: 3), Text(label, style: const TextStyle(color: Color(0xFF718096), fontSize: 12))]));
}

int _starsFor(int score, int total) { final errors = total - score; if (errors == 0) return 3; if (errors <= 2) return 2; if (score > 0) return 1; return 0; }
class ProgressReportPage extends StatelessWidget {
  final List<Ticket> tickets; final Map<int, Map<String,dynamic>> results;
  const ProgressReportPage({super.key, required this.tickets, required this.results});
  @override Widget build(BuildContext context) {
    final completed = results.length;
    final stars = results.values.fold<int>(0,(n,r)=>n+(r['stars'] as int? ?? 0));
    final errors = results.values.fold<int>(0,(n,r)=>n+(r['lastMistakes'] as int? ?? 0));
    final attempts = results.values.fold<int>(0,(n,r)=>n+(r['attempts'] as int? ?? 0));
    return Scaffold(appBar: AppBar(title: const Text('Мой отчёт')), body: ListView(padding: const EdgeInsets.all(20), children: [
      Card(color: Colors.white, child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [
        Text('Пройдено билетов: $completed из ${tickets.length}', style: const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
        const SizedBox(height:8), Text('Звёзды: $stars  •  Ошибки: $errors  •  Попытки: $attempts', style: const TextStyle(fontWeight:FontWeight.w700)),
      ]))),
      const SizedBox(height:16), const Text('Результаты по билетам',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900)),
      ...tickets.map((t) { final r=results[t.number]; return Card(color:Colors.white, child: ListTile(title:Text(t.title), subtitle:Text(r==null?'Пока не пройден':'${r['score']}/${r['total']} верных • ошибок: ${r['lastMistakes']}'), trailing:Text(r==null?'—':'★'*(r['stars'] as int),style:const TextStyle(color:Color(0xFFFFB300),fontSize:20)))); }),
      if(completed==0) const Text('Пройди первый билет, чтобы здесь появился отчёт.'),
    ]));
  }
}

class QuizPage extends StatefulWidget {
  final Ticket ticket;
  const QuizPage({super.key, required this.ticket});
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();
  static const String _neuralTtsEndpoint = String.fromEnvironment('ELEVENLABS_TTS_ENDPOINT');
  bool _isSpeaking = false;
  String? _voiceError;
  int index = 0;
  int score = 0;
  final Set<int> selected = <int>{};
  final List<int> orderedSelected = <int>[];
  int? selectedLeftPair;
  final Map<int, int> matchingSelected = <int, int>{};
  final List<int> selectedPuzzleParts = <int>[];
  final TextEditingController _rebusController = TextEditingController();
  bool checked = false;
  bool hintVisible = false;
  bool finished = false;
  final List<String> mistakes = [];

  List<Question> get questions => widget.ticket.questions;
  Question get q => questions[index];

  Future<void> _speakQuestion() async {
    await _stopSpeaking();
    setState(() { _isSpeaking = true; _voiceError = null; });
    if (_neuralTtsEndpoint.isNotEmpty) {
      try {
        final response = await http.post(
          Uri.parse(_neuralTtsEndpoint),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'text': q.text}),
        ).timeout(const Duration(seconds: 35));
        if (response.statusCode != 200) {
          throw Exception('Сервис озвучивания ответил: ${response.statusCode}');
        }
        await _audioPlayer.play(BytesSource(Uint8List.fromList(response.bodyBytes)));
        _audioPlayer.onPlayerComplete.first.then((_) {
          if (mounted) setState(() => _isSpeaking = false);
        });
        return;
      } catch (e) {
        _voiceError = 'Нейроголос временно недоступен. Включён голос телефона.';
      }
    } else {
      _voiceError = 'Нейроголос подключается; пока используется голос телефона.';
    }
    try {
      await _tts.setLanguage('ru-RU');
      await _tts.setSpeechRate(0.43);
      await _tts.setPitch(1.04);
      await _tts.setVolume(1.0);
      _tts.setCompletionHandler(() { if (mounted) setState(() => _isSpeaking = false); });
      _tts.setCancelHandler(() { if (mounted) setState(() => _isSpeaking = false); });
      await _tts.speak(q.text);
    } catch (_) {
      if (mounted) setState(() { _isSpeaking = false; _voiceError = 'Не удалось запустить озвучивание.'; });
    }
  }


  Future<void> _stopSpeaking() async {
    await _tts.stop();
    await _audioPlayer.stop();
    if (mounted) setState(() => _isSpeaking = false);
  }

  @override
  void dispose() {
    _tts.stop();
    _audioPlayer.dispose();
    _rebusController.dispose();
    super.dispose();
  }

  bool get _canSubmitAnswer => q.taskType == 'ordering'
      ? orderedSelected.length == q.answerOrder.length
      : q.taskType == 'matching'
          ? matchingSelected.length == q.pairs.length
          : q.taskType == 'rebus' && q.puzzleAnswer.isNotEmpty
              ? _rebusController.text.trim().isNotEmpty
              : q.taskType == 'multi_select'
                  ? selected.length == q.correctIndices.length
                  : selected.isNotEmpty;

  void _answer() {
    if (!_canSubmitAnswer || checked) return;
    setState(() {
      checked = true;
      final correct = _isCurrentAnswerCorrect();
      if (correct) { score++; } else { mistakes.add(q.text); }
    });
  }

  void _next() {
    _stopSpeaking();
    if (index == questions.length - 1) {
      setState(() => finished = true);
      return;
    }
    setState(() {
      index++;
      hintVisible = false;
      selected.clear();
      orderedSelected.clear();
      selectedLeftPair = null;
      matchingSelected.clear();
      selectedPuzzleParts.clear();
      _rebusController.clear();
      checked = false;
    });
  }

  Future<bool> _leave() async {
    if (finished) return true;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Завершить тренировку?'),
        content: const Text('Текущий результат этой попытки не будет сохранён.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Продолжить'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
    return shouldLeave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: finished,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || finished) return;
        final shouldExit = await _leave();
        if (shouldExit && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.ticket.title),
          centerTitle: true,
          backgroundColor: Colors.transparent,
        ),
        body: SafeArea(
          child: finished ? _result() : _questionBody(),
        ),
      ),
    );
  }

  Widget _questionBody() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Вопрос ${index + 1} из ${questions.length}',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('Баллы: $score',
                      style: const TextStyle(
                        color: Color(0xFF2878D0),
                        fontWeight: FontWeight.w800,
                      )),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: (index + 1) / questions.length,
                  minHeight: 9,
                  backgroundColor: const Color(0xFFDCE8F5),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE1EBF7)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFEAF2FB), borderRadius: BorderRadius.circular(20)), child: Text(q.difficulty, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF2878D0)))),
                    const SizedBox(height: 10),
                    if (q.sourceLabel != 'Авторское задание') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(q.sourceLabel, style: const TextStyle(fontSize: 11, color: Color(0xFF718096), fontWeight: FontWeight.w700))),
                    Text(
                      q.text,
                      style: const TextStyle(
                        fontSize: 21,
                        height: 1.35,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF17365D),
                      ),
                    ),
                    if (q.visualType.isNotEmpty) _visualAid(),
                    const SizedBox(height: 12),
                    Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(
                      onPressed: _isSpeaking ? _stopSpeaking : _speakQuestion,
                      icon: Icon(_isSpeaking ? Icons.stop_circle_outlined : Icons.record_voice_over_rounded),
                      label: Text(_isSpeaking ? 'Остановить' : 'Слушать нежным голосом'),
                    )),
                    if (_voiceError != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_voiceError!, style: const TextStyle(fontSize: 12, color: Color(0xFF718096)))),
                    const SizedBox(height: 12),
                    if (q.taskType == 'odd_one_out') const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Найди лишний вариант', style: TextStyle(color: Color(0xFF2878D0), fontWeight: FontWeight.w700))),
                    if (q.taskType == 'true_false') const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Определи, верно ли утверждение', style: TextStyle(color: Color(0xFF2878D0), fontWeight: FontWeight.w700))),
                    if (q.taskType == 'who_am_i') const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Прочитай описание и отгадай', style: TextStyle(color: Color(0xFF2878D0), fontWeight: FontWeight.w700))),
                    if (q.taskType == 'rebus') const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Собери слово по картинке и буквам', style: TextStyle(color: Color(0xFF9B651C), fontWeight: FontWeight.w700))),
                    if (q.taskType == 'logic') const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Рассуждай по шагам', style: TextStyle(color: Color(0xFF2878D0), fontWeight: FontWeight.w700))),
                    if (!checked) Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => setState(() => hintVisible = !hintVisible), icon: const Icon(Icons.lightbulb_outline), label: Text(hintVisible ? 'Скрыть подсказку' : 'Подсказка'))),
                    if (hintVisible && !checked) Container(width: double.infinity, margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFFF8E7), borderRadius: BorderRadius.circular(12)), child: Text(q.hint, style: const TextStyle(color: Color(0xFF805A16)))),
                    if (q.taskType == 'multi_select') const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Выбери все подходящие варианты', style: TextStyle(color: Color(0xFF2878D0), fontWeight: FontWeight.w700))),
                    if (q.taskType == 'ordering') ...[
                      const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Нажимай на пункты в правильной последовательности', style: TextStyle(color: Color(0xFF2878D0), fontWeight: FontWeight.w700))),
                      if (orderedSelected.isNotEmpty) Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: checked ? null : () => setState(() => orderedSelected.clear()), icon: const Icon(Icons.refresh), label: const Text('Сбросить порядок'))),
                    ],
                    if (q.taskType == 'rebus') _rebusBoard(),
                    if (q.taskType == 'logic') _logicBoard(),
                    if (q.taskType == 'matching') _matchingBoard(),
                    if (q.taskType != 'matching' && (q.taskType != 'rebus' || q.puzzleAnswer.isEmpty)) ...List.generate(q.options.length, _optionTile),
                    if (checked) _feedback(),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: checked ? _next : (_canSubmitAnswer ? _answer : null),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                checked
                    ? (index == questions.length - 1
                        ? 'Посмотреть результат'
                        : 'Следующий вопрос')
                    : 'Ответить',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _plantDiagram() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14, bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFF1F9F1), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFD8EBD8))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.eco_rounded, color: Color(0xFF32834B)), SizedBox(width: 8), Text('Строение растения', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF245B37)))]),
        const SizedBox(height: 6),
        SizedBox(height: 220, width: double.infinity, child: CustomPaint(painter: _PlantDiagramPainter())),
        const Wrap(spacing: 8, runSpacing: 8, children: [
          _PlantPartTag(color: Color(0xFF8B5A2B), name: 'Корень', detail: 'всасывает воду и соли'),
          _PlantPartTag(color: Color(0xFF32834B), name: 'Стебель', detail: 'проводит вещества'),
          _PlantPartTag(color: Color(0xFF32834B), name: 'Лист', detail: 'образует питательные вещества'),
          _PlantPartTag(color: Color(0xFFD85A72), name: 'Цветок', detail: 'участвует в размножении'),
        ]),
      ]),
    );
  }

  Widget _foodChainDiagram() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14, bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFF1F7FF), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFD9E8FA))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Схема пищевой сети из задания № 15', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF17365D))),
        const SizedBox(height: 4),
        const Text('Стрелки идут от пищи к тому, кто её ест.', style: TextStyle(fontSize: 12, color: Color(0xFF60758C))),
        const SizedBox(height: 8),
        SizedBox(height: 190, width: double.infinity, child: CustomPaint(painter: _FoodChainGraphPainter())),
      ]),
    );
  }

  Widget _visualAid() {
    // The old plant diagram occupied too much vertical space and pushed answer choices below the fold.
    // Keep the question and its answer choices visible without this oversized illustration.
    if (q.visualType == 'plant_parts') return const SizedBox.shrink();
    if (q.visualType == 'food_chain') return _foodChainDiagram();
    final title = {
      'map_legend': 'Условные обозначения карты',
      'world_map': 'Материки Земли',
      'russia_tatarstan': 'Россия и Республика Татарстан',
      'air_experiment': 'Опыт с воздухом',
      'plant_parts': 'Строение растения',
      'water_cycle': 'Круговорот воды в природе',
      'weather_tools': 'Приборы метеоролога',
      'food_chain': 'Пищевая цепь',
      'seed_dispersal': 'Распространение семян',
      'space_objects': 'Небесные тела',
      'compass': 'Ориентирование по компасу',
    }[q.visualType] ?? 'Иллюстрация к заданию';
    final rows = q.visualType == 'water_cycle'
        ? const [(Icons.water_drop, 'Испарение', 'Вода превращается в пар'), (Icons.cloud, 'Облака', 'Пар охлаждается'), (Icons.air, 'Ветер', 'Перемещает облака'), (Icons.umbrella, 'Осадки', 'Дождь или снег')]
        : q.visualType == 'map_legend'
        ? const [(Icons.water, 'Водоём', 'Синий цвет'), (Icons.terrain, 'Высоты', 'Коричневый цвет'), (Icons.forest, 'Растительность', 'Зелёный цвет')]
        : q.visualType == 'world_map'
            ? const [(Icons.public, 'Евразия', 'Самый большой материк'), (Icons.public, 'Африка', 'Пересекается экватором'), (Icons.public, 'Америка', 'Северная и Южная'), (Icons.landscape, 'Австралия', 'Материк и страна')]
            : q.visualType == 'russia_tatarstan'
                ? const [(Icons.public, 'Россия', 'Страна'), (Icons.location_on, 'Татарстан', 'Республика в России')]
                : q.visualType == 'air_experiment'
                    ? const [(Icons.thermostat, 'Нагревание', 'Воздух расширяется'), (Icons.ac_unit, 'Охлаждение', 'Воздух сжимается'), (Icons.air, 'Движение', 'Меняется объём воздуха')]
                    : q.visualType == 'plant_parts'
                        ? const [(Icons.eco, 'Лист', 'Образует питательные вещества'), (Icons.grass, 'Корень', 'Поглощает воду'), (Icons.account_tree, 'Стебель', 'Проводит вещества'), (Icons.local_florist, 'Цветок', 'Участвует в размножении')]
                        : q.visualType == 'weather_tools'
                            ? const [(Icons.thermostat, 'Термометр', 'Температура'), (Icons.speed, 'Барометр', 'Давление'), (Icons.air, 'Флюгер', 'Направление ветра'), (Icons.water_drop, 'Осадкомер', 'Количество осадков')]
                            : q.visualType == 'food_chain'
                                ? const [(Icons.grass, 'Растение', 'Производитель'), (Icons.bug_report, 'Гусеница', 'Растительноядное'), (Icons.flutter_dash, 'Птица', 'Питается гусеницей'), (Icons.pets, 'Хищник', 'Охотится на птиц')]
                                : q.visualType == 'seed_dispersal'
                                    ? const [(Icons.air, 'Ветер', 'Лёгкие семена'), (Icons.pets, 'Животные', 'Колючки и плоды'), (Icons.spa, 'Саморассеивание', 'Стручки и коробочки'), (Icons.water, 'Вода', 'Плавучие плоды')]
                                    : q.visualType == 'space_objects'
                                        ? const [(Icons.public, 'Планета', 'Вращается вокруг звезды'), (Icons.wb_sunny, 'Звезда', 'Излучает свет'), (Icons.star, 'Созвездие', 'Узор из звёзд'), (Icons.nightlight_round, 'Луна', 'Спутник Земли')]
                                        : const [(Icons.explore, 'Компас', 'Помогает найти стороны горизонта'), (Icons.north, 'Север', 'Вверх на карте обычно'), (Icons.south, 'Юг', 'Противоположен северу'), (Icons.compare_arrows, 'Восток / запад', 'Направления по сторонам')];
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14, bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFF1F7FF), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFD9E8FA))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.auto_awesome_mosaic_outlined, color: Color(0xFF2878D0)), const SizedBox(width: 8), Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF17365D))))]),
        if (q.visualType == 'russia_tatarstan') SizedBox(height: 130, width: double.infinity, child: CustomPaint(painter: _RussiaTatarstanPainter())),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: rows.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: rows.length == 3 ? 3 : 2, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: rows.length == 3 ? 0.95 : 1.25),
          itemBuilder: (context, i) => Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE1EBF7))),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(rows[i].$1, size: 30, color: const Color(0xFF2878D0)),
              const SizedBox(height: 5),
              Text(rows[i].$2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF17365D))),
              const SizedBox(height: 3),
              Text(rows[i].$3, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, height: 1.15, color: Color(0xFF60758C))),
            ]),
          ),
        ),
        const SizedBox(height: 7),
        const Text('Рассмотри рисунок и используй признаки для решения задачи.', style: TextStyle(fontSize: 11, color: Color(0xFF718096))),
      ]),
    );
  }

  Widget _rebusBoard() {
    if (q.puzzleItems.isEmpty) return const SizedBox.shrink();
    final builtWord = _rebusController.text;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFFFF8E7), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFF0D99B))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.extension_rounded, color: Color(0xFF9B651C)), SizedBox(width: 8), Expanded(child: Text('Черновик: собери или впиши слово', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF805A16))))]),
        const SizedBox(height: 8),
        const Text('Нажимай фрагменты или напечатай ответ. До кнопки «Ответить» можно исправлять буквы.', style: TextStyle(fontSize: 12, color: Color(0xFF805A16))),
        const SizedBox(height: 10),
        TextField(
          controller: _rebusController,
          enabled: !checked,
          textCapitalization: TextCapitalization.characters,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Твой вариант слова',
            filled: true,
            fillColor: Colors.white,
            prefixIcon: const Icon(Icons.edit_rounded, color: Color(0xFF9B651C)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8D7A8))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8D7A8))),
          ),
          style: const TextStyle(fontSize: 22, letterSpacing: 1.5, fontWeight: FontWeight.w900, color: Color(0xFF5D4A25)),
        ),
        const SizedBox(height: 12),
        Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: List.generate(q.puzzleItems.length, (i) {
          final isUsed = selectedPuzzleParts.contains(i);
          return InkWell(
            onTap: checked ? null : () => setState(() {
              if (isUsed) {
                selectedPuzzleParts.remove(i);
              } else {
                selectedPuzzleParts.add(i);
              }
              _rebusController.text = selectedPuzzleParts.map((part) => (q.puzzleValues.length == q.puzzleItems.length ? q.puzzleValues[part] : q.puzzleItems[part])).join();
              _rebusController.selection = TextSelection.collapsed(offset: _rebusController.text.length);
            }),
            borderRadius: BorderRadius.circular(13),
            child: AnimatedContainer(duration: const Duration(milliseconds: 160), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), decoration: BoxDecoration(color: isUsed ? const Color(0xFFFFE7A8) : Colors.white, borderRadius: BorderRadius.circular(13), border: Border.all(color: isUsed ? const Color(0xFFC18A24) : const Color(0xFFE8D7A8), width: isUsed ? 2 : 1)), child: Text(q.puzzleItems[i], style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFF5D4A25)))),
          );
        })),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Выбрано фрагментов: ${selectedPuzzleParts.length}', style: const TextStyle(fontSize: 12, color: Color(0xFF805A16))),
          TextButton.icon(onPressed: (selectedPuzzleParts.isEmpty && _rebusController.text.isEmpty) || checked ? null : () => setState(() { selectedPuzzleParts.clear(); _rebusController.clear(); }), icon: const Icon(Icons.refresh), label: const Text('Очистить')),
        ]),
      ]),
    );
  }

  Widget _logicBoard() {
    if (q.logicClues.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: const Color(0xFFF1F7FF), borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFD9E8FA))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.psychology_alt_rounded, color: Color(0xFF2878D0)), SizedBox(width: 8), Text('Логические подсказки', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF17365D)))]),
        const SizedBox(height: 10),
        ...List.generate(q.logicClues.length, (i) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(radius: 12, backgroundColor: const Color(0xFFDCEBFA), child: Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF245B91)))),
            const SizedBox(width: 9),
            Expanded(child: Text(q.logicClues[i], style: const TextStyle(height: 1.35, fontWeight: FontWeight.w600))),
          ]),
        )),
        const Text('Используй все подсказки и выбери вывод, который из них следует.', style: TextStyle(fontSize: 12, color: Color(0xFF52708E))),
      ]),
    );
  }

  Widget _matchingBoard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Сначала выбери понятие слева, затем его объяснение справа.', style: TextStyle(color: Color(0xFF2878D0), fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        ...List.generate(q.pairs.length, (leftIndex) {
          final chosenRight = matchingSelected[leftIndex];
          final isCorrect = checked && chosenRight == leftIndex;
          final color = checked ? (isCorrect ? const Color(0xFFE2F7EA) : const Color(0xFFFFE7E5)) : selectedLeftPair == leftIndex ? const Color(0xFFE5F1FF) : Colors.white;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: checked ? null : () => setState(() => selectedLeftPair = leftIndex),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14), border: Border.all(color: selectedLeftPair == leftIndex ? const Color(0xFF2878D0) : const Color(0xFFE1EBF7), width: selectedLeftPair == leftIndex ? 2 : 1)),
                child: Row(children: [
                  CircleAvatar(radius: 13, child: Text('${leftIndex + 1}')),
                  const SizedBox(width: 10),
                  Expanded(child: Text(q.pairs[leftIndex].left, style: const TextStyle(fontWeight: FontWeight.w700))),
                  if (chosenRight != null) const Icon(Icons.link, color: Color(0xFF2878D0)),
                ]),
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        const Text('Выбери подходящее объяснение:', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        ...List.generate(q.pairs.length, (rightIndex) {
          final pairIndex = q.rightOrder.isEmpty ? rightIndex : q.rightOrder[rightIndex];
          int? owner;
          for (final entry in matchingSelected.entries) {
            if (entry.value == pairIndex) { owner = entry.key; break; }
          }
          final used = owner != null;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: checked || selectedLeftPair == null || (used && owner != selectedLeftPair) ? null : () => setState(() {
                matchingSelected.remove(selectedLeftPair);
                matchingSelected[selectedLeftPair!] = pairIndex;
                selectedLeftPair = null;
              }),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(color: used ? const Color(0xFFEAF2FB) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE1EBF7))),
                child: Text('${String.fromCharCode(65 + rightIndex)}. ${q.pairs[pairIndex].right}', style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          );
        }),
        if (!checked) Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: matchingSelected.isEmpty ? null : () => setState(() { matchingSelected.clear(); selectedLeftPair = null; }), icon: const Icon(Icons.refresh), label: const Text('Сбросить пары'))),
      ],
    );
  }

  bool _isMatchingCorrect() => matchingSelected.length == q.pairs.length && List.generate(q.pairs.length, (i) => matchingSelected[i] == i).every((v) => v);

  bool _isCurrentAnswerCorrect() => q.taskType == 'ordering' ? _isOrderCorrect() : q.taskType == 'matching' ? _isMatchingCorrect() : q.taskType == 'rebus' && q.puzzleAnswer.isNotEmpty ? _rebusController.text.replaceAll(RegExp(r'\\s+'), '').toUpperCase() == q.puzzleAnswer.replaceAll(RegExp(r'\\s+'), '').toUpperCase() : selected.length == q.correctIndices.length && selected.containsAll(q.correctIndices);

  Widget _optionTile(int optionIndex) {
    final isSelected = q.taskType == 'ordering' ? orderedSelected.contains(optionIndex) : selected.contains(optionIndex);
    final isCorrect = checked && q.taskType != 'ordering' && q.correctIndices.contains(optionIndex);
    final isWrong = checked && q.taskType != 'ordering' && isSelected && !isCorrect;
    final Color tileColor = isCorrect
        ? const Color(0xFFE2F7EA)
        : isWrong
            ? const Color(0xFFFFE7E5)
            : isSelected
                ? const Color(0xFFE5F1FF)
                : Colors.white;
    final Color borderColor = isCorrect
        ? const Color(0xFF36A269)
        : isWrong
            ? const Color(0xFFE16B61)
            : isSelected
                ? const Color(0xFF2878D0)
                : const Color(0xFFE1EBF7);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: checked ? null : () => setState(() {
          if (q.taskType == 'ordering') {
            if (orderedSelected.contains(optionIndex)) { orderedSelected.remove(optionIndex); }
            else { orderedSelected.add(optionIndex); }
          } else if (q.taskType == 'multi_select') {
            if (isSelected) { selected.remove(optionIndex); } else { selected.add(optionIndex); }
          } else {
            selected..clear()..add(optionIndex);
          }
        }),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: tileColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: isSelected || isCorrect ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: isCorrect
                    ? const Color(0xFF36A269)
                    : isWrong
                        ? const Color(0xFFE16B61)
                        : const Color(0xFFEAF2FB),
                child: q.taskType == 'ordering' && orderedSelected.contains(optionIndex)
                    ? Text('${orderedSelected.indexOf(optionIndex) + 1}', style: const TextStyle(color: Color(0xFF2878D0), fontWeight: FontWeight.w900))
                    : isCorrect
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : isWrong
                        ? const Icon(Icons.close, color: Colors.white, size: 18)
                        : q.taskType == 'multi_select' && isSelected
                            ? const Icon(Icons.check, color: Color(0xFF2878D0), size: 18)
                            : Text(
                            String.fromCharCode(65 + optionIndex),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF315577),
                            ),
                          ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  q.options[optionIndex],
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isOrderCorrect() => orderedSelected.length == q.answerOrder.length && List.generate(q.answerOrder.length, (i) => orderedSelected[i] == q.answerOrder[i]).every((v) => v);

  Widget _feedback() {
    final correct = _isCurrentAnswerCorrect();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: correct ? const Color(0xFFEAF8EF) : const Color(0xFFFFF5E5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            correct ? 'Верно! Молодец!' : q.taskType == 'rebus' && q.puzzleAnswer.isNotEmpty ? 'Правильное слово: ${q.puzzleAnswer}' : q.taskType == 'ordering' ? 'Правильный порядок: ${q.answerOrder.map((i) => q.options[i]).join(' → ')}' : q.taskType == 'matching' ? 'Правильные пары: ${q.pairs.map((p) => '${p.left} — ${p.right}').join('; ')}' : 'Правильный ответ: ${q.correctIndices.map((i) => q.options[i]).join(', ')}',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: correct
                  ? const Color(0xFF237A4A)
                  : const Color(0xFF9B651C),
            ),
          ),
          const SizedBox(height: 6),
          Text(q.explanation, style: const TextStyle(height: 1.4)),
        ],
      ),
    );
  }

  Widget _result() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🏆', style: TextStyle(fontSize: 70)),
            const SizedBox(height: 12),
            const Text(
              'Тренировка завершена!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w900,
                color: Color(0xFF17365D),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '$score из ${questions.length} баллов',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2878D0),
              ),
            ),
            const SizedBox(height: 10),
            Text('★' * _starsFor(score, questions.length), style: const TextStyle(fontSize: 38, color: Color(0xFFFFB300), letterSpacing: 5)),
            Text('Ошибок: ${mistakes.length}', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFE16B61))),
            const SizedBox(height: 10),
            Text(
              score >= 16
                  ? 'Отличный результат! Так держать!'
                  : score >= 10
                      ? 'Хорошая работа! Продолжай тренироваться.'
                      : 'Не сдавайся! Повтори задания и попробуй снова.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF65778C),
              ),
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, TicketResult(score, questions.length, _starsFor(score, questions.length), List<String>.from(mistakes))),
                child: const Text('На главный экран'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                setState(() {
                  index = 0;
                  score = 0;
                  selected.clear();
                  orderedSelected.clear();
                  checked = false;
                  finished = false;
                  mistakes.clear();
                });
              },
              child: const Text('Пройти ещё раз'),
            ),
          ],
        ),
      ),
    );
  }
}


class _PlantPartTag extends StatelessWidget {
  final Color color; final String name; final String detail;
  const _PlantPartTag({required this.color, required this.name, required this.detail});
  @override Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFD8EBD8))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFF245B37))),
        Text(detail, style: const TextStyle(fontSize: 10, color: Color(0xFF607568))),
      ]),
    ]),
  );
}

class _PlantDiagramPainter extends CustomPainter {
  @override void paint(Canvas canvas, Size size) {
    final cx = size.width * .5;
    final ground = size.height * .78;
    final stem = Paint()..color = const Color(0xFF32834B)..strokeWidth = 7..strokeCap = StrokeCap.round;
    final root = Paint()..color = const Color(0xFF9A673B)..strokeWidth = 3..strokeCap = StrokeCap.round;
    final leaf = Paint()..color = const Color(0xFF55A85D);
    final vein = Paint()..color = const Color(0xFF2D7540)..strokeWidth = 1.5..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, ground), Offset(cx, size.height * .22), stem);
    canvas.drawLine(Offset(cx, ground), Offset(cx - 25, size.height * .94), root);
    canvas.drawLine(Offset(cx, ground), Offset(cx + 24, size.height * .94), root);
    canvas.drawLine(Offset(cx - 8, ground + 7), Offset(cx - 45, size.height * .9), root);
    canvas.drawLine(Offset(cx + 8, ground + 7), Offset(cx + 45, size.height * .9), root);
    canvas.drawLine(Offset(cx, size.height * .62), Offset(cx - 58, size.height * .48), stem);
    canvas.drawLine(Offset(cx, size.height * .52), Offset(cx + 58, size.height * .38), stem);
    canvas.save(); canvas.translate(cx - 60, size.height * .48); canvas.rotate(-.55);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 62, height: 30), leaf);
    canvas.drawLine(const Offset(-25, 0), const Offset(25, 0), vein); canvas.restore();
    canvas.save(); canvas.translate(cx + 60, size.height * .38); canvas.rotate(.55);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 62, height: 30), leaf);
    canvas.drawLine(const Offset(-25, 0), const Offset(25, 0), vein); canvas.restore();
    final petal = Paint()..color = const Color(0xFFE77C91);
    final fc = Offset(cx, size.height * .2);
    for (var i = 0; i < 6; i++) {
      final a = i * 3.14159 / 3;
      canvas.drawCircle(Offset(fc.dx + 13 * cos(a), fc.dy + 13 * sin(a)), 10, petal);
    }
    canvas.drawCircle(fc, 8, Paint()..color = const Color(0xFFFFC84A));
    canvas.drawLine(Offset(10, ground), Offset(size.width - 10, ground), Paint()..color = const Color(0xFFB98A58)..strokeWidth = 2);
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FoodChainGraphPainter extends CustomPainter {
  void _arrow(Canvas canvas, Offset start, Offset end) {
    final paint = Paint()..color = const Color(0xFF4779A8)..strokeWidth = 2.5..strokeCap = StrokeCap.round;
    canvas.drawLine(start, end, paint);
    final angle = atan2(end.dy - start.dy, end.dx - start.dx);
    final path = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(end.dx - 10 * cos(angle - .48), end.dy - 10 * sin(angle - .48))
      ..lineTo(end.dx - 10 * cos(angle + .48), end.dy - 10 * sin(angle + .48))
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF4779A8));
  }
  @override void paint(Canvas canvas, Size size) {
    Offset p(double x, double y) => Offset(size.width * x, size.height * y);
    final n1=p(.12,.50), n2=p(.40,.24), n3=p(.40,.76), n4=p(.78,.24), n5=p(.78,.76);
    _arrow(canvas, Offset(n1.dx+18,n1.dy-10), Offset(n2.dx-18,n2.dy+4));
    _arrow(canvas, Offset(n1.dx+18,n1.dy+10), Offset(n3.dx-18,n3.dy-4));
    _arrow(canvas, Offset(n2.dx+18,n2.dy), Offset(n4.dx-18,n4.dy));
    _arrow(canvas, Offset(n2.dx+14,n2.dy+12), Offset(n5.dx-18,n5.dy-12));
    _arrow(canvas, Offset(n3.dx+18,n3.dy), Offset(n5.dx-18,n5.dy));
    for (var i=0;i<5;i++) {
      final point=[n1,n2,n3,n4,n5][i];
      final rect=Rect.fromCenter(center:point,width:38,height:38);
      canvas.drawRRect(RRect.fromRectAndRadius(rect,const Radius.circular(9)),Paint()..color=const Color(0xFF2878D0));
      final label=TextPainter(text:TextSpan(text:'${i+1}',style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w900)),textDirection:TextDirection.ltr)..layout();
      label.paint(canvas,Offset(point.dx-label.width/2,point.dy-label.height/2));
    }
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}

class _RussiaTatarstanPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width < size.height * 1.2 ? size.width / 1.2 : size.height;
    final left = (size.width - scale * 1.2) / 2;
    final top = (size.height - scale) / 2;
    Offset p(double x, double y) => Offset(left + x * scale, top + y * scale);
    final outline = Path()
      ..moveTo(p(.08,.38).dx,p(.08,.38).dy)
      ..lineTo(p(.18,.16).dx,p(.18,.16).dy)
      ..lineTo(p(.35,.22).dx,p(.35,.22).dy)
      ..lineTo(p(.46,.08).dx,p(.46,.08).dy)
      ..lineTo(p(.61,.16).dx,p(.61,.16).dy)
      ..lineTo(p(.73,.10).dx,p(.73,.10).dy)
      ..lineTo(p(.88,.22).dx,p(.88,.22).dy)
      ..lineTo(p(1.02,.18).dx,p(1.02,.18).dy)
      ..lineTo(p(1.12,.39).dx,p(1.12,.39).dy)
      ..lineTo(p(1.02,.58).dx,p(1.02,.58).dy)
      ..lineTo(p(.91,.78).dx,p(.91,.78).dy)
      ..lineTo(p(.72,.72).dx,p(.72,.72).dy)
      ..lineTo(p(.59,.88).dx,p(.59,.88).dy)
      ..lineTo(p(.43,.76).dx,p(.43,.76).dy)
      ..lineTo(p(.25,.82).dx,p(.25,.82).dy)
      ..lineTo(p(.12,.62).dx,p(.12,.62).dy)
      ..close();
    canvas.drawPath(outline, Paint()..color=const Color(0xFFD8E8F7)..style=PaintingStyle.fill);
    canvas.drawPath(outline, Paint()..color=const Color(0xFF6D9BC8)..style=PaintingStyle.stroke..strokeWidth=2);
    final tatarstan = Path()
      ..moveTo(p(.34,.48).dx,p(.34,.48).dy)
      ..lineTo(p(.43,.42).dx,p(.43,.42).dy)
      ..lineTo(p(.50,.48).dx,p(.50,.48).dy)
      ..lineTo(p(.46,.58).dx,p(.46,.58).dy)
      ..lineTo(p(.36,.57).dx,p(.36,.57).dy)
      ..close();
    canvas.drawPath(tatarstan, Paint()..color=const Color(0xFF36A269)..style=PaintingStyle.fill);
    canvas.drawPath(tatarstan, Paint()..color=const Color(0xFF237A4A)..style=PaintingStyle.stroke..strokeWidth=2);
    final tp=TextPainter(text: const TextSpan(text:'Татарстан',style:TextStyle(color:Color(0xFF237A4A),fontSize:11,fontWeight:FontWeight.w800)),textDirection:TextDirection.ltr)..layout();
    tp.paint(canvas,p(.50,.54));
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
