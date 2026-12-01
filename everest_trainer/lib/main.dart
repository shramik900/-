import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show rootBundle;

void main() => runApp(const EverestApp());

class Question {
  final String text;
  final List<String> options;
  final int answer;
  final String explanation;
  const Question(this.text, this.options, this.answer, this.explanation);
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
      return Question(item['text'] as String, List<String>.from(item['options'] as List), item['answer'] as int, item['explanation'] as String);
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
  Question('Что из перечисленного относится к неживой природе?', ['Гриб', 'Облако', 'Берёза', 'Муравей'], 1, 'Облако не питается, не растёт и не размножается. Оно относится к неживой природе.'),
  Question('Какие условия необходимы большинству растений для роста?', ['Свет, вода, воздух и питательные вещества', 'Только пластмасса', 'Только темнота', 'Только песок'], 0, 'Растениям нужны свет, вода, воздух и минеральные вещества.'),
  Question('Какой орган удерживает растение в почве?', ['Цветок', 'Лист', 'Корень', 'Плод'], 2, 'Корни закрепляют растение в земле и помогают получать воду и минеральные вещества.'),
  Question('Выбери правильную пищевую цепь.', ['Лиса → заяц → трава', 'Трава → заяц → лиса', 'Заяц → трава → лиса', 'Трава → лиса → заяц'], 1, 'Заяц питается растениями, а лиса может охотиться на зайцев.'),
  Question('Экскурсия началась в 9:20 и закончилась в 11:05. Сколько она длилась?', ['1 час 15 минут', '1 час 35 минут', '1 час 45 минут', '2 часа 5 минут'], 2, 'От 9:20 до 10:20 прошёл час, затем ещё 45 минут.'),
  Question('Как называется прибор для измерения количества осадков?', ['Термометр', 'Осадкомер', 'Компас', 'Барометр'], 1, 'Осадкомер собирает дождевую воду и помогает определить количество осадков.'),
  Question('Как называется переход льда из твёрдого состояния в жидкое?', ['Замерзание', 'Испарение', 'Плавление', 'Конденсация'], 2, 'При нагревании лёд превращается в жидкую воду. Это плавление.'),
  Question('Утром Солнце находится на востоке. Куда направлена тень от столба?', ['На восток', 'На запад', 'На север', 'На юг'], 1, 'Тень направлена в противоположную от Солнца сторону.'),
  Question('Какая планета известна своими широкими кольцами?', ['Марс', 'Венера', 'Сатурн', 'Меркурий'], 2, 'Сатурн окружён заметной системой колец из льда и каменных частиц.'),
  Question('Из какого полезного ископаемого получают железо?', ['Железная руда', 'Каменная соль', 'Торф', 'Глина'], 0, 'Железную руду перерабатывают, чтобы получить железо.'),
  Question('К какой группе относится лягушка?', ['Рыбы', 'Земноводные', 'Пресмыкающиеся', 'Насекомые'], 1, 'Лягушки относятся к земноводным: их жизнь связана и с водой, и с сушей.'),
  Question('Посадили 8 берёз и 6 рябин. Через год засохли 2 берёзы. Сколько деревьев осталось?', ['10', '11', '12', '14'], 2, 'Всего было 8 + 6 = 14 деревьев. 14 − 2 = 12.'),
  Question('Найди лишнее слово: сосна, ель, берёза, лиса.', ['Сосна', 'Ель', 'Берёза', 'Лиса'], 3, 'Сосна, ель и берёза — деревья, а лиса — животное.'),
  Question('У какого растения семена переносятся ветром с помощью пушистого парашютика?', ['Одуванчик', 'Дуб', 'Горох', 'Каштан'], 0, 'Лёгкие семена одуванчика имеют пушистые выросты, которые помогают ветру переносить их.'),
  Question('Выбери правильный порядок круговорота воды.', ['Облака → испарение → осадки', 'Испарение → облака → осадки', 'Осадки → облака → испарение', 'Испарение → осадки → облака'], 1, 'Вода испаряется, пар охлаждается и образует облака, затем выпадают осадки.'),
  Question('Почему нельзя долго смотреть прямо на Солнце?', ['Можно повредить глаза', 'Можно испортить слух', 'Можно потерять обоняние', 'Это мешает работе сердца'], 0, 'Яркий солнечный свет может повредить сетчатку глаза.'),
  Question('Составь название природного объекта из букв: Р, Е, К, А.', ['Гора', 'Река', 'Озеро', 'Море'], 1, 'Река — естественный водный поток, который течёт по руслу.'),
  Question('Выбери верное утверждение.', ['Луна — звезда', 'Земля вращается вокруг своей оси', 'Солнце — планета', 'Все планеты одинакового размера'], 1, 'Земля вращается вокруг своей оси, а Солнце является звездой.'),
  Question('На ветке сидели 5 воробьёв. Два улетели. Сколько осталось?', ['2', '3', '4', '7'], 1, '5 − 2 = 3 воробья.'),
  Question('В какой природной зоне много высоких деревьев и лесных животных?', ['Пустыня', 'Лес', 'Арктическая пустыня', 'Степь'], 1, 'Леса отличаются большим количеством деревьев и разнообразием животных.')
];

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
      if (mounted) {
        setState(() {
          best = prefs.getInt('best_score') ?? 0;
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
    final score = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => QuizPage(ticket: ticket)));
    if (score != null && score > best) {
      final p = await SharedPreferences.getInstance();
      await p.setInt('best_score', score);
      if (mounted) setState(() => best = score);
    }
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
      const SizedBox(height: 22),
      const Text('Выбери тренировку', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF17365D))),
      const SizedBox(height: 12),
      if (loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
      if (loadError != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(loadError!, style: const TextStyle(color: Colors.red))),
      ...tickets.map(_ticketCard),
      const SizedBox(height: 18),
      const Text('Вопросы авторские и тренировочные. Они не выдаются за дословные оригинальные задания олимпиады.', style: TextStyle(color: Color(0xFF718096), fontSize: 12, height: 1.4)),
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
      const Text('Знания об окружающем мире и логические задания вперемешку.', style: TextStyle(color: Color(0xFF5C6E82), height: 1.4)),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => _start(ticket), icon: const Icon(Icons.play_arrow_rounded), label: const Text('Начать тренировку'), style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15), textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
    ])),
  );

  Widget _stat(String value, String label) => Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE1EBF7))), child: Column(children: [Text(value, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: Color(0xFF2878D0))), const SizedBox(height: 3), Text(label, style: const TextStyle(color: Color(0xFF718096), fontSize: 12))]));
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
  int? selected;
  bool checked = false;
  bool finished = false;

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
    super.dispose();
  }

  void _answer() {
    if (selected == null || checked) return;
    setState(() {
      checked = true;
      if (selected == q.answer) score++;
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
      selected = null;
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
    return WillPopScope(
      onWillPop: _leave,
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
                    Text(
                      q.text,
                      style: const TextStyle(
                        fontSize: 21,
                        height: 1.35,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF17365D),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(
                      onPressed: _isSpeaking ? _stopSpeaking : _speakQuestion,
                      icon: Icon(_isSpeaking ? Icons.stop_circle_outlined : Icons.record_voice_over_rounded),
                      label: Text(_isSpeaking ? 'Остановить' : 'Слушать нежным голосом'),
                    )),
                    if (_voiceError != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_voiceError!, style: const TextStyle(fontSize: 12, color: Color(0xFF718096)))),
                    const SizedBox(height: 12),
                    ...List.generate(q.options.length, _optionTile),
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
              onPressed: checked
                  ? _next
                  : (selected == null ? null : _answer),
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

  Widget _optionTile(int optionIndex) {
    final isSelected = selected == optionIndex;
    final isCorrect = checked && optionIndex == q.answer;
    final isWrong = checked && isSelected && !isCorrect;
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
        onTap: checked
            ? null
            : () => setState(() => selected = optionIndex),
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
                child: isCorrect
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : isWrong
                        ? const Icon(Icons.close, color: Colors.white, size: 18)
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

  Widget _feedback() {
    final correct = selected == q.answer;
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
            correct ? 'Верно! Молодец!' : 'Правильный ответ: ${q.options[q.answer]}',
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
                onPressed: () => Navigator.pop(context, score),
                child: const Text('На главный экран'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                setState(() {
                  index = 0;
                  score = 0;
                  selected = null;
                  checked = false;
                  finished = false;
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
