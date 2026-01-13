import 'package:flutter/material.dart';
import 'screen3.dart';
import 'screen4.dart';


class Screen2 extends StatefulWidget {
  const Screen2({super.key});

  @override
  State<Screen2> createState() => _Screen2State();
}

class _Screen2State extends State<Screen2> {
  int _currentIndex = 0;


  final List<_Habit> _habits = [];
  // ====== 每日打卡歷史（先不用資料庫，存在記憶體）======
  final Map<String, _DayRecord> _history = {}; // key = yyyy-MM-dd

  String _dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }


  DateTime? _lastCheckInDate; // 上次完成打卡日期
  int _streak = 0; // 連續打卡天數
  String _lastNote = ''; // 上次備註

  String _todayText() {
    final now = DateTime.now();
    return '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';
  }

  int get _doneCount => _habits.where((h) => h.doneToday).length;

  void _toggleHabit(int index) {
    setState(() {
      _habits[index].doneToday = !_habits[index].doneToday;
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isYesterday(DateTime last, DateTime today) {
    final lastDate = DateTime(last.year, last.month, last.day);
    final todayDate = DateTime(today.year, today.month, today.day);
    return todayDate.difference(lastDate).inDays == 1;
  }

  void _completeCheckIn(String note) {
    final now = DateTime.now();

    setState(() {
      // 一鍵完成所有習慣
      for (final h in _habits) {
        h.doneToday = true;
      }

      // streak 更新邏輯
      if (_lastCheckInDate == null) {
        _streak = 1;
      } else if (_isSameDay(_lastCheckInDate!, now)) {
        // 今天已打過卡：streak 不變
      } else if (_isYesterday(_lastCheckInDate!, now)) {
        _streak += 1;
      } else {
        _streak = 1;
      }

      _lastCheckInDate = now;
      _lastNote = note.trim();
      final key = _dateKey(now);
      _history[key] = _DayRecord(
        dateKey: key,
        displayDate: _todayText(),
        done: _habits.length, // 因為你是一鍵完成全部
        total: _habits.length,
        note: _lastNote,
      );

    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已完成今日打卡')),
    );
  }

  void _resetToday() {
    setState(() {
      for (final h in _habits) {
        h.doneToday = false;
      }
    });
  }

  // ========= 新增習慣 =========
  Future<void> _addHabit() async {
    final controller = TextEditingController();

    final String? name = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('新增習慣'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: '例如：背單字 20 個',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, null),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                final text = controller.text.trim();
                if (text.isEmpty) return;
                Navigator.pop(ctx, text);
              },
              child: const Text('新增'),
            ),
          ],
        );
      },
    );

    if (name == null || name.trim().isEmpty) return;

    setState(() {
      _habits.insert(
        0,
        _Habit(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: name.trim(),
        ),
      );
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已新增：$name')),
    );
  }

  // ========= 刪除習慣（搭配 Undo）=========
  void _removeHabit(int index) {
    if (index < 0 || index >= _habits.length) return;

    final removed = _habits[index];
    setState(() {
      _habits.removeAt(index);
    });

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已刪除：${removed.name}'),
        action: SnackBarAction(
          label: '復原',
          onPressed: () {
            setState(() {
              _habits.insert(index, removed);
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 讓「新增」在首頁/打卡頁都出現（我的頁就不顯示）
    final showFab = _currentIndex == 0 || _currentIndex == 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('習慣打卡'),
        actions: [
          if (showFab)
            IconButton(
              onPressed: _addHabit,
              icon: const Icon(Icons.add),
              tooltip: '新增習慣',
            ),
        ],
      ),
      floatingActionButton: showFab
          ? FloatingActionButton(
        onPressed: _addHabit,
        child: const Icon(Icons.add),
      )
          : null,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          // 0: 首頁
          _HomePage(
            todayText: _todayText(),
            total: _habits.length,
            done: _doneCount,
            streak: _streak,
            lastNote: _lastNote,
            habits: _habits,
            onToggleHabit: _toggleHabit,
            onGoCheckIn: () => setState(() => _currentIndex = 1),
            onAddHabit: _addHabit,
            onRemoveHabit: _removeHabit,
          ),

          // 1: 打卡頁（screen3.dart）
          Screen3(
            todayText: _todayText(),
            total: _habits.length,
            done: _doneCount,
            streak: _streak,
            habits: _habits,
            lastNote: _lastNote,
            onToggleHabit: _toggleHabit,
            onCompleteCheckIn: _completeCheckIn,
            onResetToday: _resetToday,
            onBackHome: () => setState(() => _currentIndex = 0),

            // 新增/刪除 也給打卡頁用
            onAddHabit: _addHabit,
            onRemoveHabit: _removeHabit,
          ),

          Screen4(
            history: _history,
            streak: _streak,
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: '首頁'),
          BottomNavigationBarItem(icon: Icon(Icons.check_circle_outline), label: '打卡'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: '我的'),
        ],
      ),
    );
  }
}

class _HomePage extends StatelessWidget {
  final String todayText;
  final int total;
  final int done;
  final int streak;
  final String lastNote;

  final List<_Habit> habits;
  final void Function(int index) onToggleHabit;
  final VoidCallback onGoCheckIn;

  // 新增 / 刪除
  final Future<void> Function() onAddHabit;
  final void Function(int index) onRemoveHabit;

  const _HomePage({
    required this.todayText,
    required this.total,
    required this.done,
    required this.streak,
    required this.lastNote,
    required this.habits,
    required this.onToggleHabit,
    required this.onGoCheckIn,
    required this.onAddHabit,
    required this.onRemoveHabit,
  });

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : done / total;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('今天：$todayText',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text('今日完成度：$done / $total'),
                    const SizedBox(height: 8),
                    Text('連續打卡：$streak 天'),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: progress),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: onGoCheckIn,
                        child: const Text('去打卡'),
                      ),
                    ),
                    if (lastNote.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        '上次備註：$lastNote',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('今日習慣', style: Theme.of(context).textTheme.titleLarge),
                TextButton.icon(
                  onPressed: onAddHabit,
                  icon: const Icon(Icons.add),
                  label: const Text('新增'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (habits.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('你還沒有建立任何習慣，按「新增」開始。'),
              )
            else
              ...List.generate(habits.length, (i) {
                final habit = habits[i];

                return Dismissible(
                  key: ValueKey(habit.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    color: Colors.redAccent,
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) => onRemoveHabit(i),
                  child: Card(
                    child: ListTile(
                      title: Text(habit.name),
                      subtitle: Text(habit.doneToday ? '已完成' : '未完成'),
                      trailing: Checkbox(
                        value: habit.doneToday,
                        onChanged: (_) => onToggleHabit(i),
                      ),
                      onTap: () => onToggleHabit(i),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _Habit {
  final String id;
  final String name;
  bool doneToday;

  _Habit({
    required this.id,
    required this.name,
    this.doneToday = false,
  });
}
class _DayRecord {
  final String dateKey; // yyyy-MM-dd
  final String displayDate; // 你想顯示用（例如 2026/01/07）
  final int done;
  final int total;
  final String note;

  _DayRecord({
    required this.dateKey,
    required this.displayDate,
    required this.done,
    required this.total,
    required this.note,
  });
}
