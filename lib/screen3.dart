import 'package:flutter/material.dart';

class Screen3 extends StatefulWidget {
  final String todayText;
  final int total;
  final int done;
  final int streak;
  final List<dynamic> habits; // dynamic：避免跟 Screen2 的 _Habit 綁死
  final String lastNote;

  final void Function(int index) onToggleHabit;
  final void Function(String note) onCompleteCheckIn;
  final VoidCallback onResetToday;
  final VoidCallback onBackHome;

  // ✅ 新增 / 刪除（從 Screen2 傳進來）
  final Future<void> Function() onAddHabit;
  final void Function(int index) onRemoveHabit;

  const Screen3({
    super.key,
    required this.todayText,
    required this.total,
    required this.done,
    required this.streak,
    required this.habits,
    required this.lastNote,
    required this.onToggleHabit,
    required this.onCompleteCheckIn,
    required this.onResetToday,
    required this.onBackHome,
    required this.onAddHabit,
    required this.onRemoveHabit,
  });

  @override
  State<Screen3> createState() => _Screen3State();
}

class _Screen3State extends State<Screen3> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.lastNote);
  }

  @override
  void didUpdateWidget(covariant Screen3 oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lastNote != widget.lastNote &&
        _noteController.text != widget.lastNote) {
      _noteController.text = widget.lastNote;
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.total == 0 ? 0.0 : widget.done / widget.total;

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
                    Text(
                      '打卡日期：${widget.todayText}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text('完成度：${widget.done} / ${widget.total}'),
                    const SizedBox(height: 8),
                    Text('連續打卡：${widget.streak} 天'),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: progress),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: ElevatedButton(
                              onPressed: widget.onBackHome,
                              child: const Text('回首頁'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: ElevatedButton(
                              onPressed: widget.onResetToday,
                              child: const Text('重置今日'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ✅ 標題列 + 新增按鈕
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('今天要完成的習慣',
                    style: Theme.of(context).textTheme.titleLarge),
                TextButton.icon(
                  onPressed: widget.onAddHabit,
                  icon: const Icon(Icons.add),
                  label: const Text('新增'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // ✅ 清單（支援滑動刪除）
            if (widget.habits.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('你還沒有建立任何習慣，按右上角新增。'),
              )
            else
              ...List.generate(widget.habits.length, (i) {
                final h = widget.habits[i];

                // key：優先用 h.id，沒有就用 index
                final keyValue = (h is dynamic && (h.id != null))
                    ? h.id.toString()
                    : 'idx_$i';

                return Dismissible(
                  key: ValueKey(keyValue),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    color: Colors.redAccent,
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) => widget.onRemoveHabit(i),
                  child: Card(
                    child: ListTile(
                      title: Text(h.name.toString()),
                      subtitle: Text(h.doneToday == true ? '已完成' : '未完成'),
                      trailing: Checkbox(
                        value: h.doneToday == true,
                        onChanged: (_) => widget.onToggleHabit(i),
                      ),
                      onTap: () => widget.onToggleHabit(i),
                    ),
                  ),
                );
              }),

            const SizedBox(height: 12),
            Text('今日備註（可不填）', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: '例如：今天精神不錯，運動完成；喝水有點不足',
              ),
            ),

            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  widget.onCompleteCheckIn(_noteController.text);
                },
                child: const Text('完成今日打卡'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
