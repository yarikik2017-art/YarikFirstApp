import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:torch_light/torch_light.dart';

void main() {
  runApp(const FlipperSimApp());
}

class FlipperSimApp extends StatelessWidget {
  const FlipperSimApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PalkaFlipper Zero',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF141414),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF8200),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const FlipperDeviceShell(),
    );
  }
}

// ==========================================
// КОРПУС И ЭКРАН FLIPPER ZERO
// ==========================================
class FlipperDeviceShell extends StatefulWidget {
  const FlipperDeviceShell({super.key});

  @override
  State<FlipperDeviceShell> createState() => _FlipperDeviceShellState();
}

class _FlipperDeviceShellState extends State<FlipperDeviceShell> {
  int _selectedMenu = 0;
  String? _activeApp; // null = главное меню

  final _menuItems = [
    {'id': 'badusb', 'title': 'BadUSB', 'sub': 'DuckyScript & Симулятор ПК', 'icon': Icons.usb},
    {'id': 'subghz', 'title': 'Sub-GHz', 'sub': 'Анализатор частот 433/868', 'icon': Icons.waves},
    {'id': 'nfc', 'title': 'NFC / RFID', 'sub': 'Дампы карт и ключей', 'icon': Icons.contactless},
    {'id': 'ir', 'title': 'Infrared', 'sub': 'Универсальный ИК-пульт', 'icon': Icons.settings_remote},
    {'id': 'gpio', 'title': 'GPIO / Свет', 'sub': 'Генератор сигналов и вспышка', 'icon': Icons.memory},
  ];

  void _moveUp() {
    if (_activeApp != null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedMenu = (_selectedMenu - 1 + _menuItems.length) % _menuItems.length;
    });
  }

  void _moveDown() {
    if (_activeApp != null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedMenu = (_selectedMenu + 1) % _menuItems.length;
    });
  }

  void _pressOk() {
    if (_activeApp != null) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _activeApp = _menuItems[_selectedMenu]['id'] as String;
    });
  }

  void _pressBack() {
    HapticFeedback.lightImpact();
    if (_activeApp != null) {
      setState(() {
        _activeApp = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      body: SafeArea(
        child: Column(
          children: [
            // Верхняя оранжевая рамка корпуса Flipper
            Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFF8200),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF8200).withOpacity(0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Статус-бар внутри экрана Flipper
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF9800),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.pets, size: 16, color: Colors.black),
                            SizedBox(width: 6),
                            Text(
                              'PALKA-FLIPPER v2.6',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'monospace',
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            const Icon(Icons.sd_card, size: 15, color: Colors.black),
                            const SizedBox(width: 4),
                            const Icon(Icons.bluetooth, size: 15, color: Colors.black),
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.black, width: 1.5),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: const Text(
                                '100%',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Основной LCD экран (оранжево-чёрный стиль)
                  Container(
                    height: 430,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF8C00),
                      border: Border.all(color: Colors.black, width: 3),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(10)),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(7)),
                      child: _buildScreenContent(),
                    ),
                  ),
                ],
              ),
            ),

            // Аппаратная крестовина управления (D-Pad) внизу
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Кнопка Назад
                    _HardwareButton(
                      icon: Icons.undo,
                      label: 'BACK',
                      color: const Color(0xFFFF8200),
                      onTap: _pressBack,
                    ),
                    // Крестовина Вверх / ОК / Вниз
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _DpadArrow(icon: Icons.keyboard_arrow_up, onTap: _moveUp),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: _pressOk,
                          child: Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF8200),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white24, width: 2),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'OK',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        _DpadArrow(icon: Icons.keyboard_arrow_down, onTap: _moveDown),
                      ],
                    ),
                    // Быстрый переход в меню
                    _HardwareButton(
                      icon: Icons.home,
                      label: 'MENU',
                      color: Colors.grey.shade800,
                      iconColor: Colors.white,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(() {
                          _activeApp = null;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScreenContent() {
    if (_activeApp == 'badusb') return const BadUsbModule();
    if (_activeApp == 'subghz') return const SubGhzModule();
    if (_activeApp == 'nfc') return const NfcRfidModule();
    if (_activeApp == 'ir') return const InfraredModule();
    if (_activeApp == 'gpio') return const GpioTorchModule();

    // Главное меню Flipper
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          color: Colors.black.withOpacity(0.1),
          child: const Text(
            '🐬 Дельфин готов к работе! Выбери модуль:',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
              fontSize: 12,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: _menuItems.length,
            itemBuilder: (context, index) {
              final item = _menuItems[index];
              final isSelected = index == _selectedMenu;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedMenu = index;
                    _activeApp = item['id'] as String;
                  });
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.black : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.black,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item['icon'] as IconData,
                        color: isSelected ? const Color(0xFFFF8C00) : Colors.black,
                        size: 26,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['title'] as String,
                              style: TextStyle(
                                color: isSelected ? const Color(0xFFFF8C00) : Colors.black,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'monospace',
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              item['sub'] as String,
                              style: TextStyle(
                                color: isSelected ? Colors.white70 : Colors.black87,
                                fontFamily: 'monospace',
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: isSelected ? const Color(0xFFFF8C00) : Colors.black,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DpadArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _DpadArrow({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 54,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.grey.shade800,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }
}

class _HardwareButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  const _HardwareButton({
    required this.icon,
    required this.label,
    required this.color,
    this.iconColor = Colors.black,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 1. МОДУЛЬ BADUSB (DUCKYSCRIPT + СИМУЛЯТОР ПК)
// ==========================================
class BadUsbModule extends StatefulWidget {
  const BadUsbModule({super.key});

  @override
  State<BadUsbModule> createState() => _BadUsbModuleState();
}

class _BadUsbModuleState extends State<BadUsbModule> {
  final TextEditingController _scriptController = TextEditingController();
  String _pcScreenLog = '> Ожидание подключения USB...\n';
  bool _isRunning = false;

  final _presets = [
    {
      'name': 'Блокнот Приветствие',
      'code': 'DELAY 500\nGUI r\nDELAY 300\nSTRING notepad\nENTER\nDELAY 500\nSTRING Privet ot Yarik Flipper!\nENTER\nSTRING Sistema proverena.',
    },
    {
      'name': 'Матрица в CMD',
      'code': 'GUI r\nDELAY 300\nSTRING cmd\nENTER\nDELAY 400\nSTRING color 0a && dir /s\nENTER',
    },
    {
      'name': 'Фейк-обновление',
      'code': 'GUI r\nDELAY 300\nSTRING msedge --kiosk https://fakeupdate.net/win10ue/\nENTER',
    },
  ];

  @override
  void initState() {
    super.initState();
    _scriptController.text = _presets[0]['code'] as String;
  }

  Future<void> _executeDuckyScript() async {
    if (_isRunning) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _isRunning = true;
      _pcScreenLog = '[USB HID] Устройство опознано как клавиатура!\n';
    });

    final lines = _scriptController.text.split('\n');
    for (final rawLine in lines) {
      if (!mounted) return;
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('REM')) continue;

      if (line.startsWith('DELAY ')) {
        final ms = int.tryParse(line.substring(6).trim()) ?? 300;
        setState(() {
          _pcScreenLog += '[ПАУЗА ${ms}мс]\n';
        });
        await Future.delayed(Duration(milliseconds: ms.clamp(100, 1500)));
      } else if (line.startsWith('STRING ')) {
        final text = line.substring(7);
        setState(() {
          _pcScreenLog += '⌨️ Печать: ';
        });
        for (int i = 0; i < text.length; i++) {
          if (!mounted) return;
          await Future.delayed(const Duration(milliseconds: 35));
          setState(() {
            _pcScreenLog += text[i];
          });
        }
        setState(() {
          _pcScreenLog += '\n';
        });
      } else if (line == 'ENTER') {
        HapticFeedback.lightImpact();
        setState(() {
          _pcScreenLog += '[НАЖАТ ENTER]\n';
        });
        await Future.delayed(const Duration(milliseconds: 200));
      } else if (line.startsWith('GUI ')) {
        final key = line.substring(4);
        HapticFeedback.mediumImpact();
        setState(() {
          _pcScreenLog += '[WIN + ${key.toUpperCase()}] Открыто окно Выполнить\n';
        });
        await Future.delayed(const Duration(milliseconds: 250));
      }
    }

    if (mounted) {
      setState(() {
        _pcScreenLog += '✅ Пейлоад успешно выполнен!';
        _isRunning = false;
      });
    }
  }

  @override
  void dispose() {
    _scriptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          color: Colors.black,
          child: const Text(
            'BAD-USB // DUCKYSCRIPT ENGINE',
            style: TextStyle(
              color: Color(0xFFFF8C00),
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ),
        // Пресеты скриптов
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            children: _presets.map((p) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ActionChip(
                  backgroundColor: Colors.black,
                  label: Text(
                    p['name'] as String,
                    style: const TextStyle(color: Color(0xFFFF8C00), fontSize: 11),
                  ),
                  onPressed: () {
                    setState(() {
                      _scriptController.text = p['code'] as String;
                    });
                  },
                ),
              );
            }).toList(),
          ),
        ),
        // Редактор кода
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: TextField(
            controller: _scriptController,
            maxLines: 4,
            style: const TextStyle(
              color: Colors.black,
              fontFamily: 'monospace',
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white.withOpacity(0.85),
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.all(8),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: const Color(0xFFFF8C00),
              ),
              onPressed: _isRunning ? null : _executeDuckyScript,
              icon: const Icon(Icons.play_arrow),
              label: Text(_isRunning ? 'ВЫПОЛНЕНИЕ...' : 'ЗАПУСТИТЬ PAYLOAD'),
            ),
          ),
        ),
        // Виртуальный монитор целевого ПК
        Expanded(
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0F0A),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.black, width: 2),
            ),
            child: SingleChildScrollView(
              child: Text(
                _pcScreenLog,
                style: const TextStyle(
                  color: Colors.greenAccent,
                  fontFamily: 'monospace',
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ==========================================
// 2. МОДУЛЬ SUB-GHZ (АНАЛИЗАТОР И ГЕНЕРАТОР)
// ==========================================
class SubGhzModule extends StatefulWidget {
  const SubGhzModule({super.key});

  @override
  State<SubGhzModule> createState() => _SubGhzModuleState();
}

class _SubGhzModuleState extends State<SubGhzModule> {
  String _selectedFreq = '433.92 МГц';
  bool _isScanning = true;
  bool _isTransmitting = false;
  Timer? _waveTimer;
  var _bars = [0.2, 0.5, 0.3, 0.8, 0.4, 0.6, 0.2, 0.9, 0.5, 0.3, 0.7, 0.4];
  final _random = Random();

  final _frequencies = ['315.00 МГц', '433.92 МГц', '868.35 МГц'];

  @override
  void initState() {
    super.initState();
    _startWave();
  }

  void _startWave() {
    _waveTimer = Timer.periodic(const Duration(milliseconds: 140), (_) {
      if (!mounted) return;
      if (_isScanning || _isTransmitting) {
        setState(() {
          _bars = List.generate(
            14,
            (_) => _isTransmitting
                ? 0.6 + _random.nextDouble() * 0.4
                : 0.1 + _random.nextDouble() * 0.65,
          );
        });
      }
    });
  }

  Future<void> _sendSignalPacket() async {
    HapticFeedback.heavyImpact();
    setState(() {
      _isTransmitting = true;
    });
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() {
        _isTransmitting = false;
      });
    }
  }

  @override
  void dispose() {
    _waveTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          color: Colors.black,
          child: Text(
            'SUB-GHZ // $_selectedFreq',
            style: const TextStyle(
              color: Color(0xFFFF8C00),
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _frequencies.map((freq) {
              final active = _selectedFreq == freq;
              return ChoiceChip(
                selectedColor: Colors.black,
                label: Text(
                  freq,
                  style: TextStyle(
                    color: active ? const Color(0xFFFF8C00) : Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
                selected: active,
                onSelected: (_) {
                  setState(() {
                    _selectedFreq = freq;
                  });
                },
              );
            }).toList(),
          ),
        ),
        // Осциллограф спектра
        Container(
          height: 140,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _bars.map((val) {
              return Container(
                width: 14,
                height: 110 * val,
                decoration: BoxDecoration(
                  color: _isTransmitting ? Colors.redAccent : const Color(0xFFFF8C00),
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _isTransmitting
              ? '>>> ПЕРЕДАЧА ПАКЕТА KEE-LOQ <<<'
              : _isScanning
                  ? 'Прослушивание эфира... RSSI: -74 dBm'
                  : 'Сканер на паузе',
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black,
                    side: const BorderSide(color: Colors.black, width: 2),
                  ),
                  onPressed: () {
                    setState(() {
                      _isScanning = !_isScanning;
                    });
                  },
                  icon: Icon(_isScanning ? Icons.pause : Icons.radar),
                  label: Text(_isScanning ? 'Пауза' : 'Скан'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: const Color(0xFFFF8C00),
                  ),
                  onPressed: _isTransmitting ? null : _sendSignalPacket,
                  icon: const Icon(Icons.cell_tower),
                  label: const Text('ОТПРАВИТЬ'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ==========================================
// 3. МОДУЛЬ NFC / RFID (ЭМУЛЯТОР КАРТ)
// ==========================================
class NfcRfidModule extends StatefulWidget {
  const NfcRfidModule({super.key});

  @override
  State<NfcRfidModule> createState() => _NfcRfidModuleState();
}

class _NfcRfidModuleState extends State<NfcRfidModule> {
  static const String _cardsKey = 'palka_flipper_cards_v1';
  String? _emulatingUid;

  var _cards = [
    {'name': 'Домофон Подъезд', 'type': 'EM-Marine 125kHz', 'uid': '04:A3:8F:12'},
    {'name': 'Школьный пропуск', 'type': 'Mifare Classic 1K', 'uid': '7B:19:E0:4C'},
    {'name': 'Карта Тройка / Транспорт', 'type': 'Mifare Plus', 'uid': '91:00:5D:FA'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cardsKey);
    if (saved != null) {
      final decoded = jsonDecode(saved) as List;
      setState(() {
        _cards = decoded
            .map((e) => {
                  'name': e['name'] as String,
                  'type': e['type'] as String,
                  'uid': e['uid'] as String,
                })
            .toList();
      });
    }
  }

  Future<void> _saveCards() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cardsKey, jsonEncode(_cards));
  }

  void _generateRandomCard() {
    HapticFeedback.mediumImpact();
    final r = Random();
    String hex() => r.nextInt(256).toRadixString(16).padLeft(2, '0').toUpperCase();
    final newUid = '${hex()}:${hex()}:${hex()}:${hex()}';
    setState(() {
      _cards.insert(0, {
        'name': 'Считанный ключ #${_cards.length + 1}',
        'type': 'Mifare Ultralight',
        'uid': newUid,
      });
    });
    _saveCards();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          color: Colors.black,
          child: const Text(
            'NFC & RFID // ЭМУЛЯЦИЯ МЕТОК',
            style: TextStyle(
              color: Color(0xFFFF8C00),
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ),
        if (_emulatingUid != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            color: Colors.black87,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '📡 ЭМУЛЯЦИЯ UID: $_emulatingUid',
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _emulatingUid = null),
                  child: const Icon(Icons.close, color: Colors.redAccent, size: 20),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: _cards.length,
            itemBuilder: (context, index) {
              final card = _cards[index];
              final isEmulating = _emulatingUid == card['uid'];
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: isEmulating ? Colors.black : Colors.black.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.black, width: 1.5),
                ),
                child: ListTile(
                  dense: true,
                  title: Text(
                    card['name'] as String,
                    style: TextStyle(
                      color: isEmulating ? const Color(0xFFFF8C00) : Colors.black,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                  ),
                  subtitle: Text(
                    '${card['type']} | UID: ${card['uid']}',
                    style: TextStyle(
                      color: isEmulating ? Colors.white70 : Colors.black87,
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                  trailing: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isEmulating ? Colors.red : Colors.black,
                      foregroundColor: const Color(0xFFFF8C00),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: () {
                      HapticFeedback.heavyImpact();
                      setState(() {
                        _emulatingUid = isEmulating ? null : card['uid'];
                      });
                    },
                    child: Text(isEmulating ? 'СТОП' : 'ЭМУЛ.'),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: const Color(0xFFFF8C00),
              ),
              onPressed: _generateRandomCard,
              icon: const Icon(Icons.add_card),
              label: const Text('СЧИТАТЬ / СОЗДАТЬ КЛЮЧ'),
            ),
          ),
        ),
      ],
    );
  }
}

// ==========================================
// 4. МОДУЛЬ INFRARED (УНИВЕРСАЛЬНЫЙ ПУЛЬТ)
// ==========================================
class InfraredModule extends StatefulWidget {
  const InfraredModule({super.key});

  @override
  State<InfraredModule> createState() => _InfraredModuleState();
}

class _InfraredModuleState extends State<InfraredModule> {
  String _lastCommand = 'Нажми любую кнопку пульта';

  void _sendIr(String cmd, String hex) {
    HapticFeedback.mediumImpact();
    setState(() {
      _lastCommand = 'ИК-сигнал: $cmd\nПротокол NEC | Код: $hex';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          color: Colors.black,
          child: const Text(
            'INFRARED // TV-B-GONE ПУЛЬТ',
            style: TextStyle(
              color: Color(0xFFFF8C00),
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            _lastCommand,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFFF8C00),
              fontFamily: 'monospace',
              fontSize: 12,
            ),
          ),
        ),
        Expanded(
          child: GridView.count(
            crossAxisCount: 2,
            padding: const EdgeInsets.all(10),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.2,
            children: [
              _IrButton(label: 'POWER OFF', icon: Icons.power_settings_new, onTap: () => _sendIr('Выключить ТВ', '0x20DF10EF')),
              _IrButton(label: 'MUTE', icon: Icons.volume_off, onTap: () => _sendIr('Без звука', '0x20DF906F')),
              _IrButton(label: 'VOL +', icon: Icons.volume_up, onTap: () => _sendIr('Громкость +', '0x20DF40BF')),
              _IrButton(label: 'VOL -', icon: Icons.volume_down, onTap: () => _sendIr('Громкость -', '0x20DFC03F')),
              _IrButton(label: 'CH +', icon: Icons.keyboard_arrow_up, onTap: () => _sendIr('Канал +', '0x20DF00FF')),
              _IrButton(label: 'CH -', icon: Icons.keyboard_arrow_down, onTap: () => _sendIr('Канал -', '0x20DF807F')),
            ],
          ),
        ),
      ],
    );
  }
}

class _IrButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _IrButton({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.black,
        foregroundColor: const Color(0xFFFF8C00),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold)),
    );
  }
}

// ==========================================
// 5. МОДУЛЬ GPIO / ВСПЫШКА И МАЯК
// ==========================================
class GpioTorchModule extends StatefulWidget {
  const GpioTorchModule({super.key});

  @override
  State<GpioTorchModule> createState() => _GpioTorchModuleState();
}

class _GpioTorchModuleState extends State<GpioTorchModule> {
  bool _pinHigh = false;
  double _pwmDuty = 50;

  Future<void> _togglePin() async {
    HapticFeedback.heavyImpact();
    final next = !_pinHigh;
    try {
      if (next) {
        await TorchLight.enableTorch();
      } else {
        await TorchLight.disableTorch();
      }
    } catch (_) {}
    setState(() {
      _pinHigh = next;
    });
  }

  @override
  void dispose() {
    TorchLight.disableTorch().catchError((_) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            color: Colors.black,
            child: const Text(
              'GPIO // УПРАВЛЕНИЕ ВЫХОДАМИ',
              style: TextStyle(
                color: Color(0xFFFF8C00),
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'PIN A7 (LED Вспышка): ${_pinHigh ? "3.3V HIGH" : "0V LOW"}',
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _pinHigh ? Colors.red : Colors.black,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            ),
            onPressed: _togglePin,
            icon: Icon(_pinHigh ? Icons.flash_on : Icons.flash_off),
            label: Text(_pinHigh ? 'ВЫКЛЮЧИТЬ PIN A7' : 'ВКЛЮЧИТЬ PIN A7'),
          ),
          const SizedBox(height: 24),
          Text(
            'ШИМ-генератор (PWM): ${_pwmDuty.round()}%',
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
          Slider(
            value: _pwmDuty,
            min: 0,
            max: 100,
            activeColor: Colors.black,
            inactiveColor: Colors.black26,
            onChanged: (v) {
              setState(() {
                _pwmDuty = v;
              });
            },
          ),
        ],
      ),
    );
  }
}
