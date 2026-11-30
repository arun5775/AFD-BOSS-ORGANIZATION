import 'dart:convert';
import 'package:http/http.dart' as http;

class BotService {
  static final BotService _instance = BotService._internal();
  factory BotService() => _instance;
  BotService._internal();

  static const String baseUrl = 'https://AFD.AFD.online';
  static const String settingsPath = '/settings.json';
  static const String usersPath = '/users.json';

  late final http.Client _client;

  BotService() {
    _client = http.Client();
  }

  Future<Map<String, dynamic>> fetchSettings() async {
    final response = await _client.get(Uri.parse('$baseUrl$settingsPath'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to fetch settings: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> fetchUserData() async {
    final response = await _client.get(Uri.parse('$baseUrl$usersPath'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to fetch user data: ${response.statusCode}');
  }

  Future<bool> placeBet(Map<String, dynamic> betData) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/bet'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(betData),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['executed'] == true; // AFD_BET_EXECUTED
    }
    return false;
  }
}