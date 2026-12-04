import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:torch_light/torch_light.dart';

void main() {
  runApp(const YarikSurvivalApp());
}

class YarikSurvivalApp extends StatelessWidget {
  const YarikSurvivalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Yarik Survival Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.orange,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final _screens = const [
    LightAndSignalsTab(),
    BatteryAndPowerTab(),
    NotesAndChecklistTab(),
    SurvivalToolsTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          HapticFeedback.selectionClick();
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.flashlight_on_outlined),
            selectedIcon: Icon(Icons.flashlight_on),
            label: 'Свет / SOS',
          ),
          NavigationDestination(
            icon: Icon(Icons.battery_charging_full_outlined),
            selectedIcon: Icon(Icons.battery_charging_full),
            label: 'Заряд',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_note_outlined),
            selectedIcon: Icon(Icons.edit_note),
            label: 'Заметки',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Инструменты',
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 1. ВКЛАДКА: ФОНАРИК, SOS, КРАСНЫЙ/ЗЕЛЁНЫЙ
// ==========================================
class LightAndSignalsTab extends StatefulWidget {
  const LightAndSignalsTab({super.key});

  @override
  State<LightAndSignalsTab> createState() => _LightAndSignalsTabState();
}

class _LightAndSignalsTabState extends State<LightAndSignalsTab> {
  bool _isTorchOn = false;
  bool _isSosActive = false;
  bool _isStrobeActive = false;
  Timer? _signalTimer;
  int _sosStep = 0;

  final _sosPattern = [
    true, false, true, false, true, false,
    true, true, true, false, true, true, true, false, true, true, true, false,
    true, false, true, false, true, false,
    false, false, false, false,
  ];

  Future<void> _setHardwareTorch(bool enable) async {
    try {
      if (enable) {
        await TorchLight.enableTorch();
      } else {
        await TorchLight.disableTorch();
      }
    } catch (_) {}
  }

  void _stopAllSignals() {
    _signalTimer?.cancel();
    _signalTimer = null;
    _isSosActive = false;
    _isStrobeActive = false;
  }

  Future<void> _toggleTorch() async {
    HapticFeedback.mediumImpact();
    _stopAllSignals();
    final nextState = !_isTorchOn;
    await _setHardwareTorch(nextState);
    setState(() {
      _isTorchOn = nextState;
    });
  }

  void _toggleSos() {
    HapticFeedback.heavyImpact();
    if (_isSosActive) {
      _stopAllSignals();
      _setHardwareTorch(false);
      setState(() {
        _isTorchOn = false;
      });
      return;
    }

    _stopAllSignals();
    _sosStep = 0;
    setState(() {
      _isSosActive = true;
    });

    _signalTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) async {
      final shouldBeOn = _sosPattern[_sosStep];
      await _setHardwareTorch(shouldBeOn);
      if (mounted) {
        setState(() {
          _isTorchOn = shouldBeOn;
        });
      }
      _sosStep = (_sosStep + 1) % _sosPattern.length;
    });
  }

  void _toggleStrobe() {
    HapticFeedback.mediumImpact();
    if (_isStrobeActive) {
      _stopAllSignals();
      _setHardwareTorch(false);
      setState(() {
        _isTorchOn = false;
      });
      return;
    }

    _stopAllSignals();
    setState(() {
      _isStrobeActive = true;
    });

    _signalTimer = Timer.periodic(const Duration(milliseconds: 120), (timer) async {
      final next = !_isTorchOn;
      await _setHardwareTorch(next);
      if (mounted) {
        setState(() {
          _isTorchOn = next;
        });
      }
    });
  }

  void _openFullScreenColor(Color color, String title) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FullScreenColorLight(color: color, title: title),
      ),
    );
  }

  @override
  void dispose() {
    _stopAllSignals();
    _setHardwareTorch(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Свет и Маяки')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    _isTorchOn ? Icons.flashlight_on : Icons.flashlight_off,
                    size: 72,
                    color: _isTorchOn ? Colors.amber : Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isSosActive
                        ? 'РЕЖИМ SOS АКТИВЕН (••• --- •••)'
                        : _isStrobeActive
                            ? 'СТРОБОСКОП АКТИВЕН'
                            : _isTorchOn
                                ? 'Фонарик включён'
                                : 'Фонарик выключен',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _toggleTorch,
                          icon: const Icon(Icons.power_settings_new),
                          label: Text(_isTorchOn && !_isSosActive && !_isStrobeActive
                              ? 'Выключить'
                              : 'Включить'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: _toggleSos,
                          style: FilledButton.styleFrom(
                            backgroundColor: _isSosActive ? Colors.red : null,
                            foregroundColor: _isSosActive ? Colors.white : null,
                          ),
                          icon: const Icon(Icons.sos),
                          label: const Text('SOS'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _toggleStrobe,
                      icon: const Icon(Icons.flash_on),
                      label: Text(_isStrobeActive
                          ? 'Остановить стробоскоп'
                          : 'Маяк-стробоскоп'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Экранный тактический свет',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _ColorScreenButton(
                  color: Colors.red.shade900,
                  label: 'Красный\n(Ночной)',
                  onTap: () => _openFullScreenColor(
                      const Color(0xFFFF0000), 'Красный ночной свет'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ColorScreenButton(
                  color: Colors.green.shade800,
                  label: 'Зелёный\n(Карты)',
                  onTap: () => _openFullScreenColor(
                      const Color(0xFF00FF00), 'Зелёный свет для карт'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ColorScreenButton(
                  color: Colors.white,
                  textColor: Colors.black,
                  label: 'Белый\n(Максимум)',
                  onTap: () =>
                      _openFullScreenColor(Colors.white, 'Белый прожектор'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ColorScreenButton extends StatelessWidget {
  final Color color;
  final Color textColor;
  final String label;
  final VoidCallback onTap;

  const _ColorScreenButton({
    required this.color,
    this.textColor = Colors.white,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 90,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24),
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class FullScreenColorLight extends StatelessWidget {
  final Color color;
  final String title;

  const FullScreenColorLight({
    super.key,
    required this.color,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: color,
      body: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: SafeArea(
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$title\n(Нажми на экран, чтобы выйти)',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 2. ВКЛАДКА: ЗАРЯД И ЭНЕРГОСБЕРЕЖЕНИЕ
// ==========================================
class BatteryAndPowerTab extends StatefulWidget {
  const BatteryAndPowerTab({super.key});

  @override
  State<BatteryAndPowerTab> createState() => _BatteryAndPowerTabState();
}

class _BatteryAndPowerTabState extends State<BatteryAndPowerTab> {
  double _batteryPercent = 65;
  int _modeIndex = 1;

  final _powerTips = [
    {'title': 'Включить Авиарежим (поиск сети жрёт 40% заряда)', 'done': false},
    {'title': 'Снизить яркость экрана до минимума', 'done': false},
    {'title': 'Отключить Bluetooth, Wi-Fi и AirDrop', 'done': false},
    {'title': 'Включить режим энергосбережения в iOS', 'done': false},
    {'title': 'Держать телефон в тепле (на морозе АКБ садится в 3 раза быстрее)', 'done': false},
    {'title': 'Закрыть фоновые приложения', 'done': false},
  ];

  String _calculateRemainingTime() {
    final maxHours = _modeIndex == 0
        ? 36.0
        : _modeIndex == 1
            ? 14.0
            : 4.5;
    final totalMinutes = ((_batteryPercent / 100.0) * maxHours * 60).round();
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    return '$hours ч $minutes мин';
  }

  @override
  Widget build(BuildContext context) {
    final color = _batteryPercent > 50
        ? Colors.green
        : _batteryPercent > 20
            ? Colors.orange
            : Colors.red;

    return Scaffold(
      appBar: AppBar(title: const Text('Контроль Заряда')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.battery_std, size: 44, color: color),
                      const SizedBox(width: 8),
                      Text(
                        '${_batteryPercent.round()}%',
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _batteryPercent,
                    min: 1,
                    max: 100,
                    divisions: 99,
                    label: '${_batteryPercent.round()}%',
                    onChanged: (val) {
                      setState(() {
                        _batteryPercent = val;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('Эконом')),
                      ButtonSegment(value: 1, label: Text('Обычный')),
                      ButtonSegment(value: 2, label: Text('Фонарь/GPS')),
                    ],
                    selected: {_modeIndex},
                    onSelectionChanged: (newSet) {
                      setState(() {
                        _modeIndex = newSet.first;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Прогноз работы: ~ ${_calculateRemainingTime()}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Чеклист спасения батареи',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...List.generate(_powerTips.length, (index) {
            final tip = _powerTips[index];
            final isDone = tip['done'] as bool;
            return CheckboxListTile(
              value: isDone,
              title: Text(
                tip['title'] as String,
                style: TextStyle(
                  decoration: isDone ? TextDecoration.lineThrough : null,
                ),
              ),
              onChanged: (val) {
                setState(() {
                  _powerTips[index]['done'] = val ?? false;
                });
              },
            );
          }),
        ],
      ),
    );
  }
}

// ==========================================
// 3. ВКЛАДКА: ЗАМЕТКИ И ЧЕКЛИСТ ВЫЖИВАНИЯ
// ==========================================
class NotesAndChecklistTab extends StatefulWidget {
  const NotesAndChecklistTab({super.key});

  @override
  State<NotesAndChecklistTab> createState() => _NotesAndChecklistTabState();
}

class _NotesAndChecklistTabState extends State<NotesAndChecklistTab> {
  final TextEditingController _noteTitleController = TextEditingController();
  final TextEditingController _noteBodyController = TextEditingController();
  final TextEditingController _taskController = TextEditingController();

  static const String _notesKey = 'yarik_survival_notes_v1';
  static const String _tasksKey = 'yarik_survival_tasks_v1';

  var _notes = [
    {
      'title': 'Координаты базы',
      'body': 'Запас воды и спичек спрятан под навесом у старого дуба.',
    },
  ];

  var _tasks = [
    {'title': 'Нож / Мультитул', 'done': true},
    {'title': 'Огниво или зажигалка', 'done': true},
    {'title': 'Фляга с водой (1.5 л)', 'done': false},
    {'title': 'Аптечка и бинты', 'done': false},
    {'title': 'Пауэрбанк и кабель Lightning/USB-C', 'done': false},
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedNotes = prefs.getString(_notesKey);
    final savedTasks = prefs.getString(_tasksKey);

    setState(() {
      if (savedNotes != null) {
        final decoded = jsonDecode(savedNotes) as List;
        _notes = decoded
            .map((e) => {
                  'title': e['title'] as String,
                  'body': e['body'] as String,
                })
            .toList();
      }
      if (savedTasks != null) {
        final decoded = jsonDecode(savedTasks) as List;
        _tasks = decoded
            .map((e) => {
                  'title': e['title'] as String,
                  'done': e['done'] as bool,
                })
            .toList();
      }
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_notesKey, jsonEncode(_notes));
    await prefs.setString(_tasksKey, jsonEncode(_tasks));
  }

  void _showAddNoteDialog() {
    _noteTitleController.clear();
    _noteBodyController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Новая заметка'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _noteTitleController,
              decoration: const InputDecoration(
                labelText: 'Заголовок',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteBodyController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Текст заметки...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final title = _noteTitleController.text.trim();
              final body = _noteBodyController.text.trim();
              if (title.isNotEmpty || body.isNotEmpty) {
                setState(() {
                  _notes.insert(0, {
                    'title': title.isEmpty ? 'Без названия' : title,
                    'body': body,
                  });
                });
                _saveData();
              }
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _addTask() {
    final text = _taskController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _tasks.add({'title': text, 'done': false});
      _taskController.clear();
    });
    _saveData();
  }

  @override
  void dispose() {
    _noteTitleController.dispose();
    _noteBodyController.dispose();
    _taskController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Заметки и Снаряжение'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.note), text: 'Заметки'),
              Tab(icon: Icon(Icons.checklist), text: 'Рюкзак'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Scaffold(
              floatingActionButton: FloatingActionButton.extended(
                onPressed: _showAddNoteDialog,
                icon: const Icon(Icons.add),
                label: const Text('Заметка'),
              ),
              body: _notes.isEmpty
                  ? const Center(child: Text('Заметок пока нет'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _notes.length,
                      itemBuilder: (context, index) {
                        final note = _notes[index];
                        return Card(
                          child: ListTile(
                            title: Text(
                              note['title'] as String,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(note['body'] as String),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () {
                                setState(() {
                                  _notes.removeAt(index);
                                });
                                _saveData();
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _taskController,
                          decoration: const InputDecoration(
                            hintText: 'Добавить предмет в рюкзак...',
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: (_) => _addTask(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _addTask,
                        child: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _tasks.length,
                    itemBuilder: (context, index) {
                      final task = _tasks[index];
                      final isDone = task['done'] as bool;
                      return ListTile(
                        leading: Checkbox(
                          value: isDone,
                          onChanged: (val) {
                            setState(() {
                              _tasks[index]['done'] = val ?? false;
                            });
                            _saveData();
                          },
                        ),
                        title: Text(
                          task['title'] as String,
                          style: TextStyle(
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () {
                            setState(() {
                              _tasks.removeAt(index);
                            });
                            _saveData();
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 4. ВКЛАДКА: ИНСТРУМЕНТЫ И СПРАВОЧНИК
// ==========================================
class SurvivalToolsTab extends StatefulWidget {
  const SurvivalToolsTab({super.key});

  @override
  State<SurvivalToolsTab> createState() => _SurvivalToolsTabState();
}

class _SurvivalToolsTabState extends State<SurvivalToolsTab> {
  final TextEditingController _morseInputController = TextEditingController();
  String _morseOutput = '';
  int _timerSeconds = 0;
  Timer? _stopwatchTimer;
  bool _isTimerRunning = false;

  final _morseAlphabet = {
    'А': '•-', 'Б': '-•••', 'В': '•--', 'Г': '--•', 'Д': '-••',
    'Е': '•', 'Ж': '•••-', 'З': '--••', 'И': '••', 'К': '-•-',
    'Л': '•-••', 'М': '--', 'Н': '-•', 'О': '---', 'П': '•--•',
    'Р': '•-•', 'С': '•••', 'Т': '-', 'У': '••-', 'Ф': '••-•',
    'Х': '••••', 'Ц': '-•-•', 'Ч': '---•', 'Ш': '----', 'Ы': '-•--',
    'Э': '••-••', 'Ю': '••--', 'Я': '•-•-',
    'S': '•••', 'O': '---', '1': '•----', '2': '••---', '3': '•••--',
  };

  final _guides = [
    {
      'title': 'Правило трёх в выживании',
      'content':
          '• 3 минуты без воздуха\n• 3 часа без укрытия в суровый холод\n• 3 дня без воды\n• 3 недели без еды',
    },
    {
      'title': 'Очистка воды в походе',
      'content':
          '1. Профильтруй воду через ткань, песок и древесный уголь от мути.\n2. Обязательно прокипяти воду минимум 5–10 минут.\n3. Дождевая вода и роса — самые чистые природные источники.',
    },
    {
      'title': 'Ориентирование без компаса',
      'content':
          '• В полдень (12:00–13:00) тень от палки указывает строго на Север.\n• Направь часовую стрелку на солнце: биссектриса угла между ней и цифрой 1 покажет Юг.\n• Полярная звезда всегда находится строго на Севере.',
    },
    {
      'title': 'Сигналы бедствия земля-воздух',
      'content':
          '• V — нужна помощь\n• X — нужна медицинская помощь\n• N — нет / отрицательно\n• Y — да / положительно\n• Три костра треугольником — международный сигнал бедствия.',
    },
  ];

  void _translateToMorse(String text) {
    final upper = text.toUpperCase();
    final buffer = StringBuffer();
    for (int i = 0; i < upper.length; i++) {
      final char = upper[i];
      if (char == ' ') {
        buffer.write(' / ');
      } else if (_morseAlphabet.containsKey(char)) {
        buffer.write('${_morseAlphabet[char]} ');
      }
    }
    setState(() {
      _morseOutput = buffer.toString().trim();
    });
  }

  void _toggleStopwatch() {
    if (_isTimerRunning) {
      _stopwatchTimer?.cancel();
      setState(() {
        _isTimerRunning = false;
      });
    } else {
      setState(() {
        _isTimerRunning = true;
      });
      _stopwatchTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() {
          _timerSeconds++;
        });
      });
    }
  }

  void _resetStopwatch() {
    _stopwatchTimer?.cancel();
    setState(() {
      _isTimerRunning = false;
      _timerSeconds = 0;
    });
  }

  String _formatTime(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _morseInputController.dispose();
    _stopwatchTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Инструменты и Справочник')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    'Таймер (кипячение воды / пульс)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatTime(_timerSeconds),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: _toggleStopwatch,
                        icon: Icon(
                            _isTimerRunning ? Icons.pause : Icons.play_arrow),
                        label: Text(_isTimerRunning ? 'Пауза' : 'Старт'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _resetStopwatch,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Сброс'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Шифратор Азбуки Морзе',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _morseInputController,
                    decoration: const InputDecoration(
                      hintText: 'Введи слово (например: SOS или ПОМОЩЬ)',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: _translateToMorse,
                  ),
                  if (_morseOutput.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SelectableText(
                      _morseOutput,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Памятка выживальщика',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ..._guides.map(
            (guide) => Card(
              child: ExpansionTile(
                title: Text(
                  guide['title'] as String,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(guide['content'] as String),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
