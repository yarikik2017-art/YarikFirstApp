import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:torch_light/torch_light.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SurvivalProApp());
}

class SurvivalProApp extends StatelessWidget {
  const SurvivalProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF090D16),
        colorScheme: const ColorScheme.dark(
          primary: Colors.cyanAccent,
          secondary: Colors.amberAccent,
        ),
      ),
      home: const SurvivalMainScreen(),
    );
  }
}

class SurvivalMainScreen extends StatefulWidget {
  const SurvivalMainScreen({super.key});

  @override
  State<SurvivalMainScreen> createState() => _SurvivalMainScreenState();
}

class _SurvivalMainScreenState extends State<SurvivalMainScreen> {
  int _tabIndex = 0;

  // Батарея
  final Battery _battery = Battery();
  int _batteryLevel = 100;
  BatteryState _batteryState = BatteryState.unknown;
  StreamSubscription<BatteryState>? _batterySub;

  // Свет и вспышка
  bool _torchOn = false;
  String _lightMode = 'none'; // none, sos, strobe
  Color? _fullScreenColor;
  Timer? _blinkTimer;

  // Секундомер и Таймер
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _ticker;
  int _countdownSeconds = 300; // 5 минут по умолчанию
  bool _countdownRunning = false;
  DateTime? _lastSecondTick;

  // Заметки и Чек-лист
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _newItemController = TextEditingController();
  List> _checklist = [
    {'title': 'Зарядить iPhone 15 и станцию WATTICO', 'done': false},
    {'title': 'Запас питьевой воды', 'done': false},
    {'title': 'Фонарик и пауэрбанк под рукой', 'done': false},
    {'title': 'Скачать офлайн-карты / кэш', 'done': false},
  ];

  @override
  void initState() {
    super.initState();
    _initBattery();
    _loadData();
    _ticker = Timer.periodic(const Duration(milliseconds: 150), (_) {
      if (!mounted) return;
      bool needUpdate = false;
      if (_stopwatch.isRunning) needUpdate = true;

      if (_countdownRunning && _countdownSeconds > 0) {
        final now = DateTime.now();
        if (_lastSecondTick == null ||
            now.difference(_lastSecondTick!).inMilliseconds >= 1000) {
          _lastSecondTick = now;
          _countdownSeconds--;
          if (_countdownSeconds == 0) {
            _countdownRunning = false;
            HapticFeedback.heavyImpact();
          }
          needUpdate = true;
        }
      }
      if (needUpdate) setState(() {});
    });
  }

  Future<void> _initBattery() async {
    try {
      final lvl = await _battery.batteryLevel;
      if (mounted) setState(() => _batteryLevel = lvl);
    } catch (_) {}

    _batterySub = _battery.onBatteryStateChanged.listen((state) async {
      final lvl = await _battery.batteryLevel;
      if (mounted) {
        setState(() {
          _batteryState = state;
          _batteryLevel = lvl;
        });
      }
    });
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    _noteController.text = prefs.getString('yarik_note_v2') ?? '';
    final savedList = prefs.getString('yarik_checklist_v2');
    if (savedList != null) {
      final decoded = jsonDecode(savedList) as List;
      setState(() {
        _checklist = decoded.map((e) => Map<String, dynamic>.from(e)).toList();
      });
    }
  }

  Future<void> _saveNote(String val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('yarik_note_v2', val);
  }

  Future<void> _saveChecklist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('yarik_checklist_v2', jsonEncode(_checklist));
  }

  Future<void> _setTorch(bool on) async {
    try {
      if (on) {
        await TorchLight.enableTorch();
      } else {
        await TorchLight.disableTorch();
      }
      if (mounted) setState(() => _torchOn = on);
    } catch (_) {}
  }

  void _stopAllLightEffects() {
    _blinkTimer?.cancel();
    _setTorch(false);
    setState(() => _lightMode = 'none');
  }

  void _toggleConstantTorch() {
    HapticFeedback.mediumImpact();
    if (_lightMode != 'none') {
      _stopAllLightEffects();
      _setTorch(true);
      return;
    }
    _setTorch(!_torchOn);
  }

  void _startSos() {
    HapticFeedback.heavyImpact();
    if (_lightMode == 'sos') {
      _stopAllLightEffects();
      return;
    }
    _stopAllLightEffects();
    setState(() => _lightMode = 'sos');
    const pattern = [
      200, 200, 200, 200, 200, 500,
      600, 200, 600, 200, 600, 500,
      200, 200, 200, 200, 200, 1200,
    ];
    int idx = 0;
    bool state = true;
    _setTorch(true);

    void step() {
      if (_lightMode != 'sos') return;
      _blinkTimer = Timer(Duration(milliseconds: pattern[idx]), () {
        if (_lightMode != 'sos') return;
        idx = (idx + 1) % pattern.length;
        state = !state;
        _setTorch(state);
        step();
      });
    }

    step();
  }

  void _startStrobe() {
    HapticFeedback.heavyImpact();
    if (_lightMode == 'strobe') {
      _stopAllLightEffects();
      return;
    }
    _stopAllLightEffects();
    setState(() => _lightMode = 'strobe');
    bool state = true;
    _setTorch(true);
    _blinkTimer = Timer.periodic(const Duration(milliseconds: 140), (_) {
      if (_lightMode != 'strobe') return;
      state = !state;
      _setTorch(state);
    });
  }

  String _formatMs(int ms) {
    final m = (ms ~/ 60000).toString().padLeft(2, '0');
    final s = ((ms ~/ 1000) % 60).toString().padLeft(2, '0');
    final t = ((ms % 1000) ~/ 100).toString();
    return '$m:$s.$t';
  }

  String _formatCountdown(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _ticker?.cancel();
    _batterySub?.cancel();
    _noteController.dispose();
    _newItemController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_fullScreenColor != null) {
      final isWhite = _fullScreenColor == Colors.white;
      return GestureDetector(
        onTap: () => setState(() => _fullScreenColor = null),
        child: Scaffold(
          backgroundColor: _fullScreenColor,
          body: Center(
            child: Text(
              'НАЖМИ НА ЭКРАН, ЧТОБЫ ВЫЙТИ',
              style: TextStyle(
                color: isWhite ? Colors.black54 : Colors.white70,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        title: const Text(
          '⚡ ВЫЖИВАЛЬЩИК ЯРИКА 2.0',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        centerTitle: true,
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildLightTab(),
          _buildToolsTab(),
          _buildBaseTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF111827),
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() => _tabIndex = i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.flashlight_on_outlined),
            selectedIcon: Icon(Icons.flashlight_on),
            label: 'Свет / SOS',
          ),
          NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer),
            label: 'Инструменты',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'База / Запасы',
          ),
        ],
      ),
    );
  }

  Widget _buildLightTab() {
    final isCharging = _batteryState == BatteryState.charging ||
        _batteryState == BatteryState.full;
    final batColor = _batteryLevel > 30
        ? Colors.greenAccent
        : (_batteryLevel > 15 ? Colors.orangeAccent : Colors.redAccent);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF151E31),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: batColor.withOpacity(0.4)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ЭНЕРГИЯ IPHONE 15',
                        style: TextStyle(color: Colors.white60, fontSize: 12)),
                    Text('$_batteryLevel%',
                        style: TextStyle(
                            color: batColor,
                            fontSize: 34,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                Chip(
                  backgroundColor: Colors.black26,
                  label: Text(isCharging ? '🔌 От сети / станции' : '🔋 Автономно'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _toggleConstantTorch,
            style: ElevatedButton.styleFrom(
              backgroundColor: (_torchOn && _lightMode == 'none')
                  ? Colors.amber
                  : const Color(0xFF1E293B),
              foregroundColor: (_torchOn && _lightMode == 'none')
                  ? Colors.black
                  : Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 20),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            icon: const Icon(Icons.flashlight_on, size: 28),
            label: Text(
              (_torchOn && _lightMode == 'none')
                  ? 'ВЫКЛЮЧИТЬ ФОНАРИК'
                  : 'ВКЛЮЧИТЬ ФОНАРИК',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _startSos,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _lightMode == 'sos'
                        ? Colors.redAccent
                        : const Color(0xFF1E293B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.sos),
                  label: Text(_lightMode == 'sos' ? 'СТОП SOS' : 'МАЯК SOS'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _startStrobe,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _lightMode == 'strobe'
                        ? Colors.purpleAccent
                        : const Color(0xFF1E293B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.flash_on),
                  label: Text(
                      _lightMode == 'strobe' ? 'СТОП СТРОБ' : 'СТРОБОСКОП'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('ПОДСВЕТКА ЭКРАНОМ (БЕЗ ВСПЫШКИ)',
              style: TextStyle(color: Colors.white60, fontSize: 12)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      setState(() => _fullScreenColor = Colors.white),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.wb_sunny),
                  label: const Text('Белая лампа'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(
                      () => _fullScreenColor = const Color(0xFF990000)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.nightlight_round),
                  label: const Text('Красный ночной'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildToolsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Телеграфный ключ
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF151E31),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Text('ТЕЛЕГРАФНЫЙ КЛЮЧ МОРЗЕ',
                    style: TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(height: 6),
                const Text(
                  'SOS: ••• ——— •••   |   ОК: ——— —•—',
                  style: TextStyle(
                      color: Colors.cyanAccent, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTapDown: (_) {
                    _stopAllLightEffects();
                    HapticFeedback.lightImpact();
                    _setTorch(true);
                  },
                  onTapUp: (_) => _setTorch(false),
                  onTapCancel: () => _setTorch(false),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 22),
                    decoration: BoxDecoration(
                      color: _torchOn ? Colors.cyanAccent : const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        _torchOn ? 'СИГНАЛ ИДЁТ!' : 'УДЕРЖИВАЙ ДЛЯ СИГНАЛА',
                        style: TextStyle(
                          color: _torchOn ? Colors.black : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Таймер обратного отсчёта
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF151E31),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Text('ТАЙМЕР ОБРАТНОГО ОТСЧЁТА',
                    style: TextStyle(color: Colors.white60, fontSize: 12)),
                Text(
                  _formatCountdown(_countdownSeconds),
                  style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace'),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('+1 мин'),
                      onPressed: () => setState(() => _countdownSeconds += 60),
                    ),
                    ActionChip(
                      label: const Text('+5 мин'),
                      onPressed: () => setState(() => _countdownSeconds += 300),
                    ),
                    ActionChip(
                      label: const Text('Сброс'),
                      onPressed: () => setState(() {
                        _countdownRunning = false;
                        _countdownSeconds = 300;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _countdownRunning = !_countdownRunning;
                      _lastSecondTick = DateTime.now();
                    });
                  },
                  child: Text(_countdownRunning ? 'Пауза' : 'Запустить таймер'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Секундомер
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF151E31),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Text('СЕКУНДОМЕР',
                    style: TextStyle(color: Colors.white60, fontSize: 12)),
                Text(
                  _formatMs(_stopwatch.elapsedMilliseconds),
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace'),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: () => setState(() {
                        _stopwatch.isRunning
                            ? _stopwatch.stop()
                            : _stopwatch.start();
                      }),
                      child: Text(_stopwatch.isRunning ? 'Пауза' : 'Старт'),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: () => setState(() {
                        _stopwatch.stop();
                        _stopwatch.reset();
                      }),
                      child: const Text('Сброс'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBaseTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('ЧЕК-ЛИСТ ВЫЖИВАНИЯ (СОХРАНЯЕТСЯ АВТОМАТИЧЕСКИ)',
              style: TextStyle(color: Colors.white60, fontSize: 12)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newItemController,
                  decoration: InputDecoration(
                    hintText: 'Добавить пункт...',
                    filled: true,
                    fillColor: const Color(0xFF151E31),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: () {
                  final text = _newItemController.text.trim();
                  if (text.isEmpty) return;
                  setState(() {
                    _checklist.add({'title': text, 'done': false});
                    _newItemController.clear();
                  });
                  _saveChecklist();
                },
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._checklist.asMap().entries.map((entry) {
            final idx = entry.key;
            final item = entry.value;
            return Card(
              color: const Color(0xFF151E31),
              child: CheckboxListTile(
                value: item['done'] as bool,
                title: Text(
                  item['title'] as String,
                  style: TextStyle(
                    decoration: (item['done'] as bool)
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                secondary: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.white38),
                  onPressed: () {
                    setState(() => _checklist.removeAt(idx));
                    _saveChecklist();
                  },
                ),
                onChanged: (val) {
                  setState(() => _checklist[idx]['done'] = val ?? false);
                  _saveChecklist();
                },
              ),
            );
          }),
          const SizedBox(height: 16),
          const Text('ОФЛАЙН-БЛОКНОТ (ГРАФИК СВЕТА / ЗАМЕТКИ)',
              style: TextStyle(color: Colors.white60, fontSize: 12)),
          const SizedBox(height: 8),
          TextField(
            controller: _noteController,
            onChanged: _saveNote,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'Запиши сюда график отключения света или коды...',
              filled: true,
              fillColor: const Color(0xFF151E31),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
