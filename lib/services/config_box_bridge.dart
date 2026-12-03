import '../models/bot_config_model.dart';

class ConfigBoxBridge {
  BotConfigModel fromMap(Map<String, dynamic> raw) {
    final rawInterval = (raw['intervalKey'] ?? raw['interval'] ?? 'wingo30sec').toString().trim();
    final normalizedInterval = rawInterval.isEmpty ? 'wingo30sec' : rawInterval;

    double parseDouble(dynamic v, double fallback) {
      if (v is num) return v.toDouble();
      return double.tryParse((v ?? '').toString()) ?? fallback;
    }

    double? parseNullableDouble(dynamic v) {
      if (v == null || v.toString().trim().isEmpty) return null;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString());
    }

    int parseInt(dynamic v, int fallback) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse((v ?? '').toString()) ?? fallback;
    }

    bool parseBool(dynamic v, bool fallback) {
      if (v is bool) return v;
      final s = (v ?? '').toString().toLowerCase().trim();
      if (s == 'true' || s == '1' || s == 'yes') return true;
      if (s == 'false' || s == '0' || s == 'no') return false;
      return fallback;
    }

    return BotConfigModel(
      intervalKey: normalizedInterval,
      baseStake: parseDouble(raw['baseStake'] ?? raw['stake'] ?? raw['amount'], 10.0),
      multiplier: parseDouble(raw['multiplier'] ?? raw['betMultiplier'], 2.0),
      maxSteps: parseInt(raw['maxSteps'] ?? raw['steps'], 5),
      targetProfit: parseNullableDouble(raw['targetProfit'] ?? raw['targetBalance']),
      stopLoss: parseNullableDouble(raw['stopLoss']),
      lockMarketDuringRun: parseBool(raw['lockMarketDuringRun'] ?? raw['lockMarket'], true),
    );
  }
}
