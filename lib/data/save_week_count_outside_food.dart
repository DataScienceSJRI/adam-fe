import 'package:shared_preferences/shared_preferences.dart';

class SwapCountStore {
  static const _key = 'swap_week_count';

  static Future<void> save(int count) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_key, count);
  }

  static Future<int?> load() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_key);
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}