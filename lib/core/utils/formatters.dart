/// 抖音风格的数字/时间格式化
class Fmt {
  Fmt._();

  /// 1234 -> 1234 ；12345 -> 1.2万 ；123456789 -> 1.2亿
  static String count(int n) {
    if (n < 10000) return '$n';
    if (n < 100000000) {
      final v = n / 10000;
      return '${_trim(v)}万';
    }
    final v = n / 100000000;
    return '${_trim(v)}亿';
  }

  static String _trim(double v) {
    final s = v.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  /// 秒 -> 0:07 / 1:02
  static String duration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// 相对时间：刚刚 / 3分钟前 / 2小时前 / 5天前 / 2024-05-01
  static String timeAgo(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 60) return '刚刚';
    if (d.inMinutes < 60) return '${d.inMinutes}分钟前';
    if (d.inHours < 24) return '${d.inHours}小时前';
    if (d.inDays < 30) return '${d.inDays}天前';
    return '${t.year}-${_2(t.month)}-${_2(t.day)}';
  }

  static String _2(int v) => v.toString().padLeft(2, '0');
}
