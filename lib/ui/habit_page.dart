import 'dart:async';

import 'package:flutter/material.dart';

import '../data/habit_store.dart';
import '../domain/habit.dart';
import '../domain/local_date.dart';

class HabitPage extends StatefulWidget {
  const HabitPage({super.key, required this.store, required this.now});

  final HabitStore store;
  final DateTime Function() now;

  @override
  State<HabitPage> createState() => _HabitPageState();
}

class _HabitPageState extends State<HabitPage> {
  late final AppLifecycleListener _lifecycle;
  List<Habit>? _habits;
  bool _loadFailed = false;

  LocalDate get _today => LocalDate.fromDateTime(widget.now());

  @override
  void initState() {
    super.initState();
    // 日付が変わった後に戻ってきたとき、表示を今日に合わせる。
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
    unawaited(_load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final habits = await widget.store.load();
      if (mounted) setState(() => _habits = habits);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _update(List<Habit> habits) async {
    setState(() => _habits = habits);
    try {
      await widget.store.save(habits);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('保存できませんでした')));
    }
  }

  Future<void> _add() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddHabitDialog(),
    );
    if (name == null || !mounted) return;
    final id = widget.now().microsecondsSinceEpoch.toString();
    await _update([...?_habits, Habit(id: id, name: name)]);
  }

  Future<void> _toggle(Habit target) => _update([
    for (final habit in _habits!)
      habit.id == target.id ? habit.toggle(_today) : habit,
  ]);

  Future<void> _delete(Habit target) => _update([
    for (final habit in _habits!)
      if (habit.id != target.id) habit,
  ]);

  @override
  Widget build(BuildContext context) {
    final habits = _habits;
    return Scaffold(
      appBar: AppBar(title: const Text('習慣トラッカー')),
      body: switch (habits) {
        null => Center(
          child: _loadFailed
              ? const Text('習慣を読み込めませんでした')
              : const CircularProgressIndicator(),
        ),
        [] => const Center(child: Text('最初の習慣を追加しましょう')),
        _ => ListView(
          padding: const EdgeInsets.only(bottom: 88),
          children: [for (final habit in habits) _buildTile(habit)],
        ),
      },
      floatingActionButton: habits == null
          ? null
          : FloatingActionButton(
              onPressed: _add,
              tooltip: '習慣を追加',
              child: const Icon(Icons.add),
            ),
    );
  }

  Widget _buildTile(Habit habit) {
    final today = _today;
    return ListTile(
      leading: Checkbox(
        value: habit.isDoneOn(today),
        semanticLabel: '${habit.name}を今日達成',
        onChanged: (_) => _toggle(habit),
      ),
      title: Text(habit.name),
      subtitle: Text('${habit.streak(today)}日連続'),
      trailing: IconButton(
        onPressed: () => _delete(habit),
        tooltip: '${habit.name}を削除',
        icon: const Icon(Icons.delete_outline),
      ),
    );
  }
}

class _AddHabitDialog extends StatefulWidget {
  const _AddHabitDialog();

  @override
  State<_AddHabitDialog> createState() => _AddHabitDialogState();
}

class _AddHabitDialogState extends State<_AddHabitDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = Habit.normalizeName(_controller.text);
    if (name == null) {
      setState(() => _error = '名前を入力してください');
    } else {
      Navigator.of(context).pop(name);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('習慣を追加'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      decoration: InputDecoration(labelText: '名前', errorText: _error),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('キャンセル'),
      ),
      FilledButton(onPressed: _submit, child: const Text('追加')),
    ],
  );
}
