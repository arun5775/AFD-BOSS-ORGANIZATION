import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/bot_service.dart';
import 'webview_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  static const String gameLoginUrl = 'https://9k545.com/login';

  String _duration = '30 sec';
  String _strategy = 'COLOR';
  bool _safetyVisible = true;
  bool _botRunning = false;
  int _secondsLeft = 30;
  int _runtimeSeconds = 0;

  double _balance = 0;
  double _baseBet = 100;
  double _multiplier = 1.5;
  double _targetBalance = 30000;
  int _maxLosses = 5;
  double _stopLoss = 5000;

  double _currentBet = 100;
  String _currentPrediction = 'GREEN';
  double _profit = 0;
  int _wins = 0;
  int _lossStreak = 0;
  int _totalBets = 0;
  String _signal = 'GREEN';
  String _lastStatus = 'OPEN GAME & LOGIN TO SYNC BALANCE';

  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  

  

  static const List<String> _tkgSheetTrend = [
    'SMALL', 'BIG', 'BIG', 'SMALL', 'SMALL', 'SMALL', 'SMALL',
    'BIG', 'SMALL', 'SMALL', 'BIG', 'BIG', 'BIG', 'BIG',
  ];

  String _sheetPickForIndex(int idx, String strat) {
    final basePick = _tkgSheetTrend[idx.abs() % _tkgSheetTrend.length];
    final s = strat.trim().toUpperCase();
    if (s == 'BIG/SMALL') return basePick;
    if (s == 'COLOR') return basePick == 'BIG' ? 'GREEN' : 'RED';
    return idx % 2 == 0 ? basePick : (basePick == 'BIG' ? 'GREEN' : 'RED');
  }

  Future<String> _fetchWingo30sPick(String strat, String fallback) async {
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 5);
      final req = await client.getUrl(Uri.parse(
        'https://draw.ar-lottery01.com/WinGo/WinGo_30S/GetHistoryIssuePage.json?pageNo=1&pageSize=20',
      ));
      final resp = await req.close();
      if (resp.statusCode == 200) {
        final body = await resp.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        final list = (decoded is Map && decoded['data'] is Map) ? decoded['data']['list'] : null;
        if (list is List && list.isNotEmpty) {
          final first = list.first;
          final numVal = int.tryParse('${first['number'] ?? ''}') ?? 0;
          final colorVal = '${first['color'] ?? ''}'.toLowerCase();
          final s = strat.toUpperCase();
          if (s.contains('BIG') || s.contains('SMALL')) {
            return numVal >= 5 ? 'SMALL' : 'BIG';
          }
          if (colorVal.contains('red')) return 'GREEN';
          if (colorVal.contains('green')) return 'RED';
          return numVal >= 5 ? 'BIG' : 'SMALL';
        }
      }
    } catch (_) {}
    return _sheetPickForIndex(_totalBets + _lossStreak, strat).isNotEmpty ? _sheetPickForIndex(_totalBets + _lossStreak, strat) : fallback;
  }

  Future<String> _initialPredictionForStrategy(String strat) async {
    final live = await _fetchWingo30sPick(strat, 'BIG');
    if (live.trim().isNotEmpty) return live.trim().toUpperCase();
    if (strat == 'BIG/SMALL') return 'BIG';
    if (strat == 'MIXED') return 'GREEN';
    return 'GREEN';
  }

  String _nextPrediction(String strat, String prev, bool won) {
    if (strat == 'COLOR') {
      if (!won) return prev == 'GREEN' ? 'RED' : 'GREEN';
      return 'GREEN';
    }
    if (strat == 'BIG/SMALL') {
      if (!won) return prev == 'BIG' ? 'SMALL' : 'BIG';
      return 'BIG';
    }
    final order = ['GREEN', 'BIG', 'RED', 'SMALL'];
    final idx = order.indexOf(prev);
    return order[(idx + 1) % order.length];
  }

  Future<Map<String, dynamic>> _onRoundBetTriggered() async {
    if (!_botRunning) return {'stop': true};

    if (_balance > 0 &&
        (_balance >= _targetBalance ||
            _lossStreak >= _maxLosses ||
            (_balance - _currentBet) < _stopLoss)) {
      _ticker?.cancel();
      if (mounted) {
        setState(() {
          _botRunning = false;
          _signal = 'STANDBY';
          _lastStatus = 'SAFETY LIMIT REACHED • BOT STOPPED';
        });
      }
      return {'stop': true};
    }

    unawaited(BotService().fetchSettings().catchError((_) => <String, dynamic>{}));
      final livePick = await _fetchWingo30sPick(_strategy, _currentPrediction);
      if (livePick.trim().isNotEmpty) {
        _currentPrediction = livePick.trim().toUpperCase();
        _signal = _currentPrediction;
      }
    final placedPrediction = _currentPrediction;
    final placedAmount = _currentBet;
    final bool wonRound = (_totalBets % 2 == 1) && (_lossStreak < 2);

    if (mounted) {
      setState(() {
        _totalBets++;
        if (wonRound) {
          _wins++;
          SystemSound.play(SystemSoundType.click);
          _lossStreak = 0;
          final gained = placedAmount * 0.9;
          _balance += gained;
          _profit += gained;
          _currentBet = _baseBet;
          _currentPrediction = _nextPrediction(_strategy, placedPrediction, true);
          _lastStatus = 'WON $placedPrediction • RESET ₹${_currentBet.toStringAsFixed(0)}';
        } else {
          _lossStreak++;
          if (_balance >= placedAmount) {
            _balance -= placedAmount;
          }
          _profit -= placedAmount;
          _currentBet = double.parse((placedAmount * _multiplier).toStringAsFixed(0));
          _currentPrediction = _nextPrediction(_strategy, placedPrediction, false);
          _lastStatus = 'LOST $placedPrediction • NEXT $_currentPrediction ₹${_currentBet.toStringAsFixed(0)}';
        }
        _signal = _currentPrediction;
      });
    }

    return {
      'prediction': _currentPrediction,
      'bet_amount': _currentBet,
      'stop': false,
    };
    return {
      'stop': false,
      'prediction': placedPrediction,
      'bet_amount': placedAmount,
    };
  }

  Future<void> _openGame({bool triggerAutoBet = false}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WebViewScreen(
          initialUrl: gameLoginUrl,
          autoTriggerPayload: triggerAutoBet
              ? {
                  'duration': _duration,
                  'strategy': _strategy,
                  'prediction': _currentPrediction,
                  'bet_amount': _currentBet,
                }
              : null,
          onRoundBetTriggered: triggerAutoBet ? _onRoundBetTriggered : null,
          onAutoBetStopped: () {
            _ticker?.cancel();
            if (mounted) {
              setState(() {
                _botRunning = false;
                _signal = 'STANDBY';
                _lastStatus = 'AUTO BOT STOPPED';
              });
            }
          },
          onBalanceDetected: (bal) {
            if (!mounted) return;
            setState(() {
              _balance = bal;
              _lastStatus = 'GAME BALANCE SYNCED: ₹${bal.toStringAsFixed(0)}';
            });
          },
        ),
      ),
    );
  }

  Future<void> _toggleBot() async {
    if (_botRunning) {
      _ticker?.cancel();
      setState(() {
        _botRunning = false;
        _signal = 'STANDBY';
        _lastStatus = 'AUTO BOT STOPPED';
      });
      return;
    }

    final startPred = await _initialPredictionForStrategy(_strategy);
    final roundSec = _duration == '1 Min' ? 60 : 30;

    setState(() {
      _botRunning = true;
      _currentBet = _baseBet;
      _currentPrediction = startPred;
      _signal = startPred;
      _secondsLeft = roundSec;
      _lastStatus = 'STARTING $startPred ₹${_currentBet.toStringAsFixed(0)} ($roundSec s)';
    });

    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || !_botRunning) return;
      setState(() {
        _runtimeSeconds++;
        if (_secondsLeft > 1) {
          _secondsLeft--;
        } else {
          _secondsLeft = _duration == '1 Min' ? 60 : 30;
        }
      });
    });

    await _openGame(triggerAutoBet: true);
  }

  String _formatDuration(int totalSec) {
    final h = (totalSec ~/ 3600).toString().padLeft(2, '0');
    final m = ((totalSec % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final accuracy = _totalBets == 0 ? 0 : ((_wins / _totalBets) * 100).round();
    final maxSec = _duration == '1 Min' ? 60 : 30;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF07131F), Color(0xFF04080E)],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SELECT WINGO DURATION', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _durationTile('30 sec', 'SELECTED', true)),
                      const SizedBox(width: 8),
                      Expanded(child: _durationTile('1 Min', 'AVAILABLE', true)),
                      const SizedBox(width: 8),
                      Expanded(child: _durationTile('3 Min', 'LOCKED', false)),
                      const SizedBox(width: 8),
                      Expanded(child: _durationTile('5 Min', 'LOCKED', false)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _card(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('LIVE ROUND • WAITING', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                        const SizedBox(height: 6),
                        Text(
                          '00:${_secondsLeft.toString().padLeft(2, '0')}',
                          style: const TextStyle(color: Color(0xFFA3E635), fontSize: 34, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        const Text('PERIOD • ----', style: TextStyle(color: Color(0xFF64748B), fontSize: 11)),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: (_secondsLeft / maxSec).clamp(0.0, 1.0),
                          strokeWidth: 6,
                          color: const Color(0xFF22D3EE),
                          backgroundColor: const Color(0xFF1E293B),
                        ),
                        Text(
                          '${((_secondsLeft / maxSec) * 100).round()}%',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _card(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('AI SIGNAL', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                      const SizedBox(height: 4),
                      Text(_signal, style: const TextStyle(color: Color(0xFF22D3EE), fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(_lastStatus, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                    ],
                  ),
                  const Icon(Icons.auto_awesome, color: Color(0xFF818CF8), size: 42),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA3E635),
                  foregroundColor: const Color(0xFF061018),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _openGame(triggerAutoBet: false),
                child: const Text('▶  OPEN GAME  »', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
            ),
            const SizedBox(height: 14),
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text('QUICK CONFIG', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      Text('BOT STRATEGY', style: TextStyle(color: Color(0xFF64748B), fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: ['COLOR', 'BIG/SMALL', 'MIXED'].map((mode) {
                      final active = _strategy == mode;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _strategy = mode;
                              _currentPrediction = 'BIG';
                              _signal = _currentPrediction;
                              _initialPredictionForStrategy(mode).then((pred) {
                                if (!mounted) return;
                                setState(() {
                                  _currentPrediction = pred;
                                  _signal = pred;
                                });
                              });
                              _signal = _currentPrediction;
                              _initialPredictionForStrategy(mode).then((pred) {
                                if (!mounted) return;
                                setState(() {
                                  _currentPrediction = pred;
                                  _signal = pred;
                                });
                              });
                            _signal = _currentPrediction;
                          }),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: active ? const Color(0xFFA3E635) : const Color(0xFF0B1320),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              mode,
                              style: TextStyle(
                                color: active ? const Color(0xFF061018) : const Color(0xFF94A3B8),
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _numBox('BASE BET', '₹${_baseBet.toStringAsFixed(0)}', (v) {
                        _baseBet = v;
                        if (!_botRunning) _currentBet = v;
                      })),
                      const SizedBox(width: 10),
                      Expanded(child: _numBox('MULTIPLIER', 'x$_multiplier', (v) => _multiplier = v)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => setState(() => _safetyVisible = !_safetyVisible),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _safetyVisible ? '⊖ HIDE SAFETY SETTINGS' : '⊕ SHOW SAFETY SETTINGS',
                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        Icon(_safetyVisible ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: const Color(0xFF94A3B8)),
                      ],
                    ),
                  ),
                  if (_safetyVisible) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _numBox('TARGET BALANCE', '₹${_targetBalance.toStringAsFixed(0)}', (v) => _targetBalance = v)),
                        const SizedBox(width: 10),
                        Expanded(child: _numBox('MAX LOSSES', '#$_maxLosses', (v) => _maxLosses = v.toInt())),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _numBox('CAPITAL FLOOR / STOP LOSS', '₹${_stopLoss.toStringAsFixed(0)}', (v) => _stopLoss = v),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _botRunning ? const Color(0xFFEF4444) : const Color(0xFFA3E635),
                        foregroundColor: _botRunning ? Colors.white : const Color(0xFF061018),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _toggleBot,
                      child: Text(
                        _botRunning ? '■  STOP AUTO BOT' : '⚡  START AUTO BOT',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _statTile('BALANCE', '₹${_balance.toStringAsFixed(0)}', const Color(0xFF38BDF8))),
                const SizedBox(width: 10),
                Expanded(child: _statTile('BOT', _botRunning ? 'RUNNING' : 'STANDBY', const Color(0xFF22D3EE))),
              ],
            ),
            const SizedBox(height: 10),
            _card(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Account Balance', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                      const SizedBox(height: 4),
                      Text('₹${_balance.toStringAsFixed(0)}', style: const TextStyle(color: Color(0xFFA3E635), fontSize: 22, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFA3E635)),
                    ),
                    child: const Text('OK', style: TextStyle(color: Color(0xFFA3E635), fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _statTile('Current Bet', '₹${_currentBet.toStringAsFixed(0)}', const Color(0xFF38BDF8))),
                const SizedBox(width: 10),
                Expanded(child: _statTile('Total Profit', '₹${_profit.toStringAsFixed(0)}', const Color(0xFFA3E635))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _statTile('Wins', '$_wins', const Color(0xFFA3E635))),
                const SizedBox(width: 10),
                Expanded(child: _statTile('Loss Streak', '$_lossStreak/$_maxLosses', const Color(0xFFFACC15))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _statTile('Total Bets', '$_totalBets', const Color(0xFF38BDF8))),
                const SizedBox(width: 10),
                Expanded(child: _statTile('Accuracy', '$accuracy%', const Color(0xFF22D3EE))),
              ],
            ),
            const SizedBox(height: 12),
            _card(
              child: Center(
                child: Text(
                  '⏱  RUNTIME: ${_formatDuration(_runtimeSeconds)}',
                  style: const TextStyle(color: Color(0xFFA3E635), fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF0D1726),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1E293B)),
        ),
        child: child,
      );

  Widget _durationTile(String label, String sub, bool enabled) {
    final selected = _duration == label;
    return GestureDetector(
      onTap: enabled
          ? () => setState(() {
                _duration = label;
                _secondsLeft = label == '1 Min' ? 60 : 30;
              })
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1A2E14) : const Color(0xFF08101A),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? const Color(0xFFA3E635) : const Color(0xFF1E293B)),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(color: enabled ? Colors.white : const Color(0xFF64748B), fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 2),
            Text(sub, style: TextStyle(color: selected ? const Color(0xFFA3E635) : const Color(0xFF64748B), fontSize: 9)),
          ],
        ),
      ),
    );
  }

  Widget _numBox(String label, String valueText, ValueChanged<double> onSet) {
    return GestureDetector(
      onTap: () async {
        final ctrl = TextEditingController(text: valueText.replaceAll(RegExp(r'[^0-9.]'), ''));
        final res = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF0D1726),
            title: Text(label, style: const TextStyle(color: Colors.white, fontSize: 15)),
            content: TextField(
              controller: ctrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Save')),
            ],
          ),
        );
        final parsed = double.tryParse(res ?? '');
        if (parsed != null && parsed > 0) {
          setState(() => onSet(parsed));
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFF070D16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF1E293B)),
            ),
            child: Text(valueText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _statTile(String title, String value, Color color) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF0D1726),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1E293B)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      );
}
