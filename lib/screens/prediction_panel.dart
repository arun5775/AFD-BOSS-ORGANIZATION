import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../services/bot_service.dart';

enum PredictionStatus {
  idle,
  calibrating,
  connecting,
  optimizing,
  result,
  error,
}

class PredictionResult {
  final String predictionId;
  final List<int> numbers;
  final double confidence;
  final DateTime expiresAt;
  final String algorithmVersion;

  const PredictionResult({
    required this.predictionId,
    required this.numbers,
    required this.confidence,
    required this.expiresAt,
    required this.algorithmVersion,
  });
}

class PredictionPanel extends StatefulWidget {
  const PredictionPanel({
    super.key,
    required this.onPredictionComplete,
  });
  final void Function(PredictionResult)? onPredictionComplete;

  @override
  State<PredictionPanel> createState() => _PredictionPanelState();
}

class _PredictionPanelState extends State<PredictionPanel> {
  PredictionStatus _status = PredictionStatus.idle;
  PredictionResult? _result;
  String? _error;
  final WakeLock _wakeLock = WakelockProvider.keepAwake();

  @override
  void initState() {
    super.initState();
    _wakeLock.lock();
  }

  @override
  void dispose() {
    _wakeLock.unlock();
    super.dispose();
  }

  Future<void> _startPrediction() async {
    setState(() {
      _status = PredictionStatus.calibrating;
      _error = null;
    });

    // Simulate state transitions matching binary strings
    await _simulateCalibrating();
    if (!mounted) return;
    await _simulateConnecting();
    if (!mounted) return;
    await _simulateOptimizing();
    if (!mounted) return;

    // Generate mock result
    final result = PredictionResult(
      predictionId: 'pred_${DateTime.now().millisecondsSinceEpoch}',
      numbers: [28, 35, 42],
      confidence: 94.2,
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      algorithmVersion: 'quantum_v2.3.0',
    );

    setState(() {
      _status = PredictionStatus.result;
      _result = result;
    });
    widget.onPredictionComplete?.call(result);
  }

  Future<void> _simulateCalibrating() async {
    setState(() => _status = PredictionStatus.calibrating);
    await Future.delayed(const Duration(seconds: 3));
  }

  Future<void> _simulateConnecting() async {
    setState(() => _status = PredictionStatus.connecting);
    await Future.delayed(const Duration(seconds: 4));
  }

  Future<void> _simulateOptimizing() async {
    setState(() => _status = PredictionStatus.optimizing);
    await Future.delayed(const Duration(seconds: 3));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _buildStateUI(),
      ),
    );
  }

  Widget _buildStateUI() {
    switch (_status) {
      case PredictionStatus.idle:
        return _buildIdleUI();
      case PredictionStatus.calibrating:
        return _buildCalibratingUI();
      case PredictionStatus.connecting:
        return _buildConnectingUI();
      case PredictionStatus.optimizing:
        return _buildOptimizingUI();
      case PredictionStatus.result:
        return _buildResultUI();
      case PredictionStatus.error:
        return _buildErrorUI();
    }
  }

  Widget _buildIdleUI() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'AI PREDICTION ENGINE',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        const Text(
          'v2.3.0',
          style: TextStyle(fontSize: 14, color: Color(0xFF9E9E9E)),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: _startPrediction,
          child: const Text('START PREDICTION'),
        ),
      ],
    ),
  );

  Widget _buildCalibratingUI() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation(Color(0xFF6C63FF)),
        ),
        const SizedBox(height: 24),
        const Text(
          'CALIBRATING PREDICTION MATRIX...',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        const Text(
          'Initializing quantum processors...',
          style: TextStyle(fontSize: 12, color: Color(0xFF9E9E9E)),
        ),
      ],
    ),
  );

  Widget _buildConnectingUI() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _QuantumOrbit(),
        const SizedBox(height: 24),
        const Text(
          'CONNECTING TO QUANTUM SERVER...',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        const Text(
          'CHECKING SERVER ACCESS...',
          style: TextStyle(fontSize: 12, color: Color(0xFF9E9E9E)),
        ),
      ],
    ),
  );

  Widget _buildOptimizingUI() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const LinearProgressIndicator(
          valueColor: AlwaysStoppedAnimation(Color(0xFF00D4FF)),
        ),
        const SizedBox(height: 24),
        const Text(
          'Optimizing prediction algorithms...',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        const Text(
          'Calibrating prediction matrix...',
          style: TextStyle(fontSize: 12, color: Color(0xFF9E9E9E)),
        ),
      ],
    ),
  );

  Widget _buildResultUI() {
    if (_result == null) return _buildErrorUI();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'PREDICTION GENERATED',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0A0F),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      _result!.numbers.length,
                      (i) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '${_result!.numbers[i]}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF6C63FF),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatChip(
                      label: 'Confidence',
                      value: '${_result!.confidence}%',
                    ),
                    _StatChip(
                      label: 'Expires',
                      value: '${_result!.expiresAt.difference(DateTime.now()).inHours}h',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _placeBet,
                        child: const Text('PLACE BET'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _status = PredictionStatus.idle),
                        child: const Text('REFRESH'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorUI() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.error_outline,
          size: 48,
          color: Color(0xFFFF5252),
        ),
        const SizedBox(height: 16),
        Text(
          _error ?? 'Error generating prediction',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _startPrediction,
          child: const Text('RETRY'),
        ),
      ],
    ),
  );

  Future<void> _placeBet() async {
    if (_result == null) return;
    final success = await BotService().placeBet({
      'predictionId': _result!.predictionId,
      'numbers': _result!.numbers,
      'amount': 1.0,
    });
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('AFD_BET_EXECUTED'),
          backgroundColor: Color(0xFF00E676),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bet placement failed'),
          backgroundColor: Color(0xFFFF5252),
        ),
      );
    }
  }
}

class _QuantumOrbit extends StatefulWidget {
  @override
  State<_QuantumOrbit> createState() => _QuantumOrbitState();
}

class _QuantumOrbitState extends State<_QuantumOrbit>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) => SizedBox(
        width: 80,
        height: 80,
        child: Stack(
          children: List.generate(8, (i) {
            final angle = _controller.value * 2 * 3.14159 + i * (3.14159 / 4);
            final radius = 30.0;
            return Positioned(
              left: 40 + radius * math.cos(angle) - 6,
              top: 40 + radius * math.sin(angle) - 6,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: Color.lerp(
                    const Color(0xFF6C63FF),
                    const Color(0xFF00D4FF),
                    i / 8,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: Color(0xFF9E9E9E)),
      ),
    ],
  );
}