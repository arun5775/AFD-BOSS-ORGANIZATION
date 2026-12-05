import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'webview_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  static const String gameLoginUrl = 'https://9k545.com/login';

  int _navIndex = 0;
  String _interval = 'WinGo 30s';
  String _modeType = 'MIXED';
  double _baseStake = 10.0;
  double _multiplier = 2.0;
  int _maxSteps = 5;
  bool _lockMarketDuringRun = true;

  bool _botRunning = false;
  int _stepIndex = 0;
  int _totalBets = 0;
  int _lossStreak = 0;
  double _balance = 0.0;
  String _currentPick = 'GREEN';
  String _lastStatus = 'IDLE • READY';
  Timer? _ticker;

  final TextEditingController _stakeCtrl = TextEditingController(text: '10.0');
  final TextEditingController _multCtrl = TextEditingController(text: '2.0');
  final TextEditingController _stepsCtrl = TextEditingController(text: '5');

  static const List<String> _trendPool = [
    'SMALL', 'BIG', 'BIG', 'SMALL', 'SMALL', 'SMALL', 'SMALL',
    'BIG', 'SMALL', 'SMALL', 'BIG', 'BIG', 'BIG', 'BIG',
  ];

  @override
  void initState() {
    super.initState();
    _currentPick = _computePrediction(0);
    _ticker = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      if (_botRunning) {
        setState(() {
          _currentPick = _computePrediction(_totalBets + _lossStreak);
        });
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _stakeCtrl.dispose();
    _multCtrl.dispose();
    _stepsCtrl.dispose();
    super.dispose();
  }

  String _computePrediction(int idx) {
    final base = _trendPool[idx.abs() % _trendPool.length];
    final m = _modeType.trim().toUpperCase();
    if (m == 'BIG/SMALL') return base;
    if (m == 'COLOR') return base == 'BIG' ? 'GREEN' : 'RED';
    return idx % 2 == 0 ? base : (base == 'BIG' ? 'GREEN' : 'RED');
  }

  double get _currentStake {
    final safeStep = _stepIndex.clamp(0, (_maxSteps - 1).clamp(0, 20));
    double amt = _baseStake;
    for (int i = 0; i < safeStep; i++) {
      amt *= _multiplier;
    }
    return amt;
  }

  void _syncConfigFromInputs() {
    _baseStake = (double.tryParse(_stakeCtrl.text.trim()) ?? _baseStake).clamp(1.0, 100000.0);
    _multiplier = (double.tryParse(_multCtrl.text.trim()) ?? _multiplier).clamp(1.0, 20.0);
    _maxSteps = (int.tryParse(_stepsCtrl.text.trim()) ?? _maxSteps).clamp(1, 20);
    _currentPick = _computePrediction(_totalBets + _lossStreak);
  }

  Future<String> _fetchLiveWingo30sPick() async {
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 4);
      final req = await client.getUrl(Uri.parse(
        'https://draw.ar-lottery01.com/WinGo/WinGo_30S/GetHistoryIssuePage.json?pageNo=1&pageSize=20',
      ));
      final resp = await req.close().timeout(const Duration(seconds: 4));
      if (resp.statusCode == 200) {
        final body = await resp.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        final list = decoded['data']?['list'];
        if (list is List && list.isNotEmpty) {
          final first = list.first as Map;
          final numVal = int.tryParse('${first['number'] ?? ''}') ?? 0;
          final colorVal = '${first['color'] ?? ''}'.toLowerCase();
          final m = _modeType.toUpperCase();
          if (m == 'BIG/SMALL') return numVal >= 5 ? 'SMALL' : 'BIG';
          if (m == 'COLOR') return colorVal.contains('red') ? 'GREEN' : 'RED';
          return numVal >= 5 ? 'GREEN' : 'RED';
        }
      }
    } catch (_) {}
    return _computePrediction(_totalBets + _lossStreak);
  }

  Future<Map<String, dynamic>> _onRoundBetTriggered() async {
    if (!_botRunning) return {'stop': true};
    _syncConfigFromInputs();
    final livePick = await _fetchLiveWingo30sPick();
    final stake = _currentStake;
    final nextStep = (_stepIndex + 1) % _maxSteps;
    if (mounted) {
      setState(() {
        _currentPick = livePick;
        _totalBets += 1;
        _lossStreak = nextStep == 0 ? 0 : nextStep;
        _stepIndex = nextStep;
        _lastStatus = 'LIVE PICK $livePick • ₹${stake.toStringAsFixed(0)}';
      });
    }
    return {
      'duration': _interval,
      'intervalKey': _interval.contains('1 Min') ? 'wingo1min' : 'wingo30sec',
      'prediction': livePick,
      'bet_amount': stake,
      'lockMarketDuringRun': _lockMarketDuringRun,
    };
  }

  Future<void> _startAutoEngine({required bool openWebView}) async {
    _syncConfigFromInputs();
    final pick = await _fetchLiveWingo30sPick();
    if (!mounted) return;
    setState(() {
      _botRunning = true;
      _currentPick = pick;
      _lastStatus = 'RUNNING • $pick ₹${_currentStake.toStringAsFixed(0)}';
    });
    if (openWebView) {
      await _openGameWebView(triggerAuto: true);
    }
  }

  void _stopAutoEngine() {
    setState(() {
      _botRunning = false;
      _stepIndex = 0;
      _lossStreak = 0;
      _lastStatus = 'STOPPED';
    });
  }

  Future<void> _openGameWebView({required bool triggerAuto}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WebViewScreen(
          initialUrl: gameLoginUrl,
          autoTriggerPayload: triggerAuto
              ? {
                  'duration': _interval,
                  'intervalKey': _interval.contains('1 Min') ? 'wingo1min' : 'wingo30sec',
                  'prediction': _currentPick,
                  'bet_amount': _currentStake,
                  'lockMarketDuringRun': _lockMarketDuringRun,
                }
              : null,
          onRoundBetTriggered: triggerAuto ? _onRoundBetTriggered : null,
          onAutoBetStopped: _stopAutoEngine,
          onBalanceDetected: (bal) {
            if (!mounted) return;
            setState(() => _balance = bal);
          },
        ),
      ),
    );
  }

  Widget _buildHomeSection() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1A1826), Color(0xFF121118)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF2D2A3E)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.bolt,
                        size: 18,
                        color: _botRunning ? const Color(0xFFA3E635) : const Color(0xFF9CA3AF),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'LIVE ENGINE STATUS',
                        style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _botRunning
                          ? const Color(0xFF4ADE80).withOpacity((0.14).clamp(0.0, 1.0))
                          : const Color(0xFF374151).withOpacity((0.35).clamp(0.0, 1.0)),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _botRunning ? 'RUNNING' : 'STANDBY',
                      style: TextStyle(
                        color: _botRunning ? const Color(0xFF4ADE80) : const Color(0xFFD1D5DB),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _metricTile('WALLET', '₹${_balance.toStringAsFixed(2)}', const Color(0xFF38BDF8)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _metricTile('NEXT PICK', _currentPick, const Color(0xFFA3E635)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _metricTile('STAKE', '₹${_currentStake.toStringAsFixed(0)}', Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _lastStatus,
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF14131A),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF272533)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Config Box',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              const Text('Interval', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 12)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _interval,
                dropdownColor: const Color(0xFF1D1B26),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFF1D1B26),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: 'WinGo 30s', child: Text('WinGo 30s')),
                  DropdownMenuItem(value: 'WinGo 1 Min', child: Text('WinGo 1 Min')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _interval = v);
                },
              ),
              const SizedBox(height: 12),
              const Text('Prediction Mode', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 12)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _modeType,
                dropdownColor: const Color(0xFF1D1B26),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFF1D1B26),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: 'MIXED', child: Text('MIXED (Color + Big/Small)')),
                  DropdownMenuItem(value: 'COLOR', child: Text('COLOR (GREEN / RED)')),
                  DropdownMenuItem(value: 'BIG/SMALL', child: Text('BIG / SMALL')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _modeType = v;
                      _currentPick = _computePrediction(_totalBets + _lossStreak);
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _numField('Base Stake', _stakeCtrl, (_) => _syncConfigFromInputs())),
                  const SizedBox(width: 10),
                  Expanded(child: _numField('Multiplier', _multCtrl, (_) => _syncConfigFromInputs())),
                  const SizedBox(width: 10),
                  Expanded(child: _numField('Max Steps', _stepsCtrl, (_) => _syncConfigFromInputs())),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Lock Market During Run', style: TextStyle(color: Colors.white, fontSize: 14)),
                subtitle: const Text(
                  'Keep selected interval locked while engine runs',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
                ),
                value: _lockMarketDuringRun,
                activeTrackColor: const Color(0xFF8B5CF6),
                onChanged: (v) => setState(() => _lockMarketDuringRun = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA3E635),
                  foregroundColor: const Color(0xFF061018),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _startAutoEngine(openWebView: true),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Start Bot', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D1B26),
                  foregroundColor: const Color(0xFFF87171),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0xFF332F45)),
                  ),
                ),
                onPressed: _stopAutoEngine,
                icon: const Icon(Icons.stop_rounded),
                label: const Text('Stop Bot', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF38BDF8),
            side: const BorderSide(color: Color(0xFF272533)),
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () => _openGameWebView(triggerAuto: _botRunning),
          icon: const Icon(Icons.open_in_browser),
          label: const Text('Open 9k545 Game WebView'),
        ),
      ],
    );
  }

  Widget _metricTile(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0E0D14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF232130)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 10, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: accent, fontSize: 14, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _numField(String label, TextEditingController ctrl, ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
          onChanged: onChanged,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: const Color(0xFF1D1B26),
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFF2E2B3F)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFF8B5CF6)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExploreSection() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _infoCard(
          'Explore • 9k545 & Auto Engine',
          'Target URL: $gameLoginUrl\nWallet Synced Balance: ₹${_balance.toStringAsFixed(2)}\nTotal Bets: $_totalBets • Step: $_stepIndex/$_maxSteps',
        ),
        const SizedBox(height: 12),
        _infoCard(
          'Strategy Guide',
          '• MIXED: Round index & trend-க்கு ஏற்ப BIG, SMALL, GREEN, RED மாறி வரும்.\n• COLOR: GREEN / RED signals.\n• BIG/SMALL: BIG / SMALL signals.',
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF262430),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () => _openGameWebView(triggerAuto: false),
          icon: const Icon(Icons.explore),
          label: const Text('Launch 9k545 Portal'),
        ),
      ],
    );
  }

  Widget _buildManualSection() {
    final picks = ['BIG', 'SMALL', 'GREEN', 'RED'];
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _infoCard(
          'WinGo 30s Manual Bet',
          '30-second prediction-இல் என்ன காட்டுகிறதோ (Colour, Big/Small, Mixed) அதைப் பார்த்து கீழே உள்ள பட்டனைத் தட்டி நேரடியாக bet அனுப்பலாம்.\nCurrent Predicted Pick: $_currentPick • Stake: ₹${_currentStake.toStringAsFixed(0)}',
        ),
        const SizedBox(height: 14),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFA3E635),
            side: const BorderSide(color: Color(0xFF2E2B3D)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () async {
            final live = await _fetchLiveWingo30sPick();
            if (mounted) {
              setState(() {
                _currentPick = live;
                _lastStatus = '30s PREDICTION: $live';
              });
            }
          },
          child: const Text('Refresh 30s Prediction'),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.2,
          children: picks.map((p) {
            final isSelected = _currentPick == p;
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isSelected ? const Color(0xFFA3E635) : const Color(0xFF1D1B26),
                foregroundColor: isSelected ? const Color(0xFF061018) : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                setState(() {
                  _currentPick = p;
                  _botRunning = true;
                  _lastStatus = 'MANUAL BET $p ₹${_currentStake.toStringAsFixed(0)}';
                });
                await _openGameWebView(triggerAuto: true);
              },
              child: Text('BET $p', style: const TextStyle(fontWeight: FontWeight.w800)),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _infoCard(String title, String body) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF14131A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF272533)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(body, style: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 13, height: 1.4)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['TKG Futuristic V5 Home', 'Explore', 'Manual 30s Bet'];
    final pages = [_buildHomeSection(), _buildExploreSection(), _buildManualSection()];

    return Scaffold(
      backgroundColor: const Color(0xFF0D0C10),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D0C10),
        elevation: 0,
        title: Text(titles[_navIndex], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                _botRunning ? 'RUNNING' : 'IDLE',
                style: TextStyle(
                  color: _botRunning ? const Color(0xFF4ADE80) : const Color(0xFF9CA3AF),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
      body: pages[_navIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        backgroundColor: const Color(0xFF14131A),
        selectedItemColor: const Color(0xFFA3E635),
        unselectedItemColor: const Color(0xFF9CA3AF),
        onTap: (i) => setState(() => _navIndex = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.explore), label: 'Explore'),
          BottomNavigationBarItem(icon: Icon(Icons.touch_app), label: 'Manual'),
        ],
      ),
    );
  }
}
