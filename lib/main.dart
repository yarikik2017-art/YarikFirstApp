import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:torch_light/torch_light.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SurvivalApp());
}

class SurvivalApp extends StatelessWidget {
  const SurvivalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0F19),
      ),
      home: const SurvivalHomePage(),
    );
  }
}

class SurvivalHomePage extends StatefulWidget {
  const SurvivalHomePage({super.key});

  @override
  State<SurvivalHomePage> createState() => _SurvivalHomePageState();
}

class _SurvivalHomePageState extends State<SurvivalHomePage> {
  final Battery _battery = Battery();
  int _batteryLevel = 100;
  BatteryState _batteryState = BatteryState.unknown;
  StreamSubscription<BatteryState>? _batterySubscription;

  bool _torchOn = false;
  bool _sosActive = false;
  bool _screenLightOn = false;
  Timer? _sosTimer;

  final Stopwatch _stopwatch = Stopwatch();
  Timer? _clockTimer;

  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initBattery();
    _loadNote();
    _clockTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (_stopwatch.isRunning && mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _initBattery() async {
    try {
      final level = await _battery.batteryLevel;
      if (mounted) setState(() => _batteryLevel = level);
    } catch (_) {}

    _batterySubscription = _battery.onBatteryStateChanged.listen((state) async {
      final level = await _battery.batteryLevel;
      if (mounted) {
        setState(() {
          _batteryState = state;
          _batteryLevel = level;
        });
      }
    });
  }

  Future<void> _loadNote() async {
    final prefs = await SharedPreferences.getInstance();
    _noteController.text = prefs.getString('yarik_survival_note') ?? '';
  }

  Future<void> _saveNote(String text) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('yarik_survival_note', text);
  }

  Future<void> _setTorch(bool enable) async {
    try {
      if (enable) {
        await TorchLight.enableTorch();
      } else {
        await TorchLight.disableTorch();
      }
      if (mounted) setState(() => _torchOn = enable);
    } catch (_) {}
  }

  void _toggleTorch() {
    HapticFeedback.mediumImpact();
    if (_sosActive) _stopSos();
    _setTorch(!_torchOn);
  }

  void _toggleSos() {
    HapticFeedback.heavyImpact();
    if (_sosActive) {
      _stopSos();
      return;
    }
    setState(() => _sosActive = true);
    // Паттерн SOS: 3 коротких, 3 длинных, 3 коротких
    const pattern = [
      200, 200, 200, 200, 200, 500,
      600, 200, 600, 200, 600, 500,
      200, 200, 200, 200, 200, 1200,
    ];
    int step = 0;
    bool state = true;
    _setTorch(true);

    void nextStep() {
      if (!_sosActive) return;
      _sosTimer = Timer(Duration(milliseconds: pattern[step]), () {
        if (!_sosActive) return;
        step = (step + 1) % pattern.length;
        state = !state;
        _setTorch(state);
        nextStep();
      });
    }

    nextStep();
  }

  void _stopSos() {
    _sosTimer?.cancel();
    _setTorch(false);
    if (mounted) setState(() => _sosActive = false);
  }

  String _formatStopwatch() {
    final ms = _stopwatch.elapsedMilliseconds;
    final minutes = (ms ~/ 60000).toString().padLeft(2, '0');
    final seconds = ((ms ~/ 1000) % 60).toString().padLeft(2, '0');
    final tenths = ((ms % 1000) ~/ 100).toString();
    return '$minutes:$seconds.$tenths';
  }

  @override
  void dispose() {
    _sosTimer?.cancel();
    _clockTimer?.cancel();
    _batterySubscription?.cancel();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_screenLightOn) {
      return GestureDetector(
        onTap: () => setState(() => _screenLightOn = false),
        child: const Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Text(
              'НАЖМИ В ЛЮБОЕ МЕСТО, ЧТОБЫ ВЫКЛЮЧИТЬ',
              style: TextStyle(color: Colors.black54, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      );
    }

    final isCharging = _batteryState == BatteryState.charging ||
        _batteryState == BatteryState.full;
    final batteryColor = _batteryLevel > 30
        ? Colors.greenAccent
        : (_batteryLevel > 15 ? Colors.orangeAccent : Colors.redAccent);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        title: const Text(
          '⚡ ВЫЖИВАЛЬЩИК ЯРИКА',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Блок батареи
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF161F33),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: batteryColor.withOpacity(0.4)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ЗАРЯД IPHONE 15',
                        style: TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_batteryLevel%',
                        style: TextStyle(
                          color: batteryColor,
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Chip(
                    backgroundColor: Colors.black26,
                    label: Text(
                      isCharging ? '🔌 Заряжается' : '🔋 От батареи',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Кнопки фонарика и SOS
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _toggleTorch,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _torchOn && !_sosActive
                          ? Colors.amber
                          : const Color(0xFF1E293B),
                      foregroundColor:
                          _torchOn && !_sosActive ? Colors.black : Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.flashlight_on),
                    label: Text(_torchOn && !_sosActive ? 'СВЕТ ВКЛ' : 'ФОНАРИК'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _toggleSos,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _sosActive ? Colors.redAccent : const Color(0xFF1E293B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.sos),
                    label: Text(_sosActive ? 'СТОП SOS' : 'МАЯК SOS'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Белый экран-лампа
            OutlinedButton.icon(
              onPressed: () => setState(() => _screenLightOn = true),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.cyanAccent,
                side: const BorderSide(color: Colors.cyanAccent),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.brightness_high),
              label: const Text('ЭКРАН-ЛАМПА (МЯГКИЙ СВЕТ)'),
            ),
            const SizedBox(height: 16),

            // Секундомер
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF161F33),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text(
                    'СЕКУНДОМЕР',
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  Text(
                    _formatStopwatch(),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _stopwatch.isRunning
                                ? _stopwatch.stop()
                                : _stopwatch.start();
                          });
                        },
                        child: Text(_stopwatch.isRunning ? 'Пауза' : 'Старт'),
                      ),
                      const SizedBox(width: 12),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _stopwatch.stop();
                            _stopwatch.reset();
                          });
                        },
                        child: const Text('Сброс'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Офлайн-блокнот
            const Text(
              'ОФЛАЙН-ЗАМЕТКИ (ГРАФИК СВЕТА / ПАРОЛИ)',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              onChanged: _saveNote,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Запиши сюда график света или важные заметки...',
                filled: true,
                fillColor: const Color(0xFF161F33),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
