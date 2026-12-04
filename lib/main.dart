import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:torch_light/torch_light.dart';

void main() {
  runApp(const YarikFirstApp());
}

class YarikFirstApp extends StatelessWidget {
  const YarikFirstApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YarikFirstApp',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const ChecklistScreen(),
    );
  }
}

class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key});

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  final TextEditingController _controller = TextEditingController();
  static const String _storageKey = 'yarik_checklist_v1';

  var _checklist = [
    {'title': 'Проверить фонарик', 'done': false},
    {'title': 'Собрать IPA без ошибок', 'done': true},
  ];

  bool _isTorchOn = false;

  @override
  void initState() {
    super.initState();
    _loadChecklist();
  }

  Future<void> _loadChecklist() async {
    final prefs = await SharedPreferences.getInstance();
    final savedList = prefs.getString(_storageKey);
    if (savedList != null) {
      final decoded = jsonDecode(savedList) as List;
      setState(() {
        _checklist = decoded
            .map((item) => {
                  'title': item['title'] as String,
                  'done': item['done'] as bool,
                })
            .toList();
      });
    }
  }

  Future<void> _saveChecklist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_checklist));
  }

  void _addItem() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _checklist.add({'title': text, 'done': false});
      _controller.clear();
    });
    _saveChecklist();
  }

  void _toggleItem(int index) {
    setState(() {
      _checklist[index]['done'] = !(_checklist[index]['done'] as bool);
    });
    _saveChecklist();
  }

  void _deleteItem(int index) {
    setState(() {
      _checklist.removeAt(index);
    });
    _saveChecklist();
  }

  Future<void> _toggleTorch() async {
    try {
      if (_isTorchOn) {
        await TorchLight.disableTorch();
      } else {
        await TorchLight.enableTorch();
      }
      setState(() {
        _isTorchOn = !_isTorchOn;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка фонарика: $e')),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Чеклист выживания'),
        actions: [
          IconButton(
            icon: Icon(
              _isTorchOn ? Icons.flashlight_on : Icons.flashlight_off,
              color: _isTorchOn ? Colors.amber : null,
            ),
            onPressed: _toggleTorch,
            tooltip: 'Фонарик',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Новая задача...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _addItem(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _addItem,
                  child: const Icon(Icons.add),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _checklist.length,
              itemBuilder: (context, index) {
                final item = _checklist[index];
                final isDone = item['done'] as bool;
                return ListTile(
                  leading: Checkbox(
                    value: isDone,
                    onChanged: (_) => _toggleItem(index),
                  ),
                  title: Text(
                    item['title'] as String,
                    style: TextStyle(
                      decoration: isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _deleteItem(index),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
