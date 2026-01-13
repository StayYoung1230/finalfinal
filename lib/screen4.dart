import 'package:flutter/material.dart';

class Screen4 extends StatelessWidget {
  final Map<String, dynamic> history; // 從 Screen2 傳進來（_DayRecord 的 map）
  final int streak;

  const Screen4({
    super.key,
    required this.history,
    required this.streak,
  });

  @override
  Widget build(BuildContext context) {
    // 依日期排序（新到舊）
    final records = history.values.toList();
    records.sort((a, b) => (b.dateKey as String).compareTo(a.dateKey as String));

    // 近 7 天平均完成度（只算有打卡紀錄的天）
    final last7 = records.take(7).toList();
    double avg7 = 0;
    if (last7.isNotEmpty) {
      final sum = last7.fold<double>(0, (p, r) {
        final done = (r.done as int);
        final total = (r.total as int);
        final rate = total == 0 ? 0.0 : done / total;
        return p + rate;
      });
      avg7 = sum / last7.length;
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ===== 概覽卡片 =====
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('個人統計', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Text('總打卡天數：${records.length} 天'),
                    const SizedBox(height: 6),
                    Text('目前連續打卡：$streak 天'),
                    const SizedBox(height: 12),
                    Text('近 7 天平均完成度：${(avg7 * 100).toStringAsFixed(0)}%'),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: avg7),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ===== 近 30 天格子圖（簡易）=====
            Text('近 30 天', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            _Last30Grid(records: records),

            const SizedBox(height: 16),

            // ===== 每日清單 =====
            Text('每日紀錄', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),

            if (records.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('目前還沒有任何打卡紀錄。'),
              )
            else
              ...records.map((r) {
                final done = r.done as int;
                final total = r.total as int;
                final rate = total == 0 ? 0.0 : done / total;
                final note = (r.note as String).trim();
                final dateText = r.displayDate as String;

                return Card(
                  child: ListTile(
                    title: Text(dateText),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 6),
                        Text('完成度：$done / $total'),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(value: rate),
                        if (note.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text('備註：$note', style: const TextStyle(color: Colors.black54)),
                        ],
                      ],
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

class _Last30Grid extends StatelessWidget {
  final List<dynamic> records; // 新到舊

  const _Last30Grid({required this.records});

  @override
  Widget build(BuildContext context) {
    // 建一個 dateKey -> record 的查表
    final Map<String, dynamic> byKey = {
      for (final r in records) (r.dateKey as String): r
    };

    final now = DateTime.now();
    final days = List.generate(30, (i) {
      final d = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final key = _key(d);
      final rec = byKey[key];
      double rate = 0.0;
      if (rec != null) {
        final done = rec.done as int;
        final total = rec.total as int;
        rate = total == 0 ? 0.0 : done / total;
      }
      return _GridDay(date: d, keyStr: key, rate: rate, hasRecord: rec != null);
    });

    // 5週 x 6列 或 6週x5列都可；這裡用 6列*5行不好看，改成 5列*6行不固定
    // 我們用 wrap 做 30 格，視覺上就像熱度圖
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: days.map((d) {
        // 以完成率決定深淺（不用指定顏色也可以，但這裡用灰階最穩）
        final color = d.hasRecord
            ? Color.lerp(Colors.grey.shade300, Colors.grey.shade900, d.rate)!
            : Colors.grey.shade200;

        final label = '${d.date.month}/${d.date.day}';
        return Tooltip(
          message: d.hasRecord ? '$label 完成度 ${(d.rate * 100).toStringAsFixed(0)}%' : '$label 無紀錄',
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
      }).toList(),
    );
  }

  static String _key(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }
}

class _GridDay {
  final DateTime date;
  final String keyStr;
  final double rate;
  final bool hasRecord;

  _GridDay({
    required this.date,
    required this.keyStr,
    required this.rate,
    required this.hasRecord,
  });
}

String _key(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}
