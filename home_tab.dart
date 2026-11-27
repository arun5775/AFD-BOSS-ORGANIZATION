import 'package:flutter/material.dart';
import 'prediction_panel.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Home',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 32),
          const Text(
            'AI PREDICTION ENGINE',
            style: TextStyle(fontSize: 18, color: Color(0xFF9E9E9E)),
          ),
          const SizedBox(height: 24),
          PredictionPanel(
            onPredictionComplete: (result) {
              // Handle prediction result
              print('Prediction complete: ${result.numbers}');
            },
          ),
          const SizedBox(height: 32),
          const Text(
            'QUANTUM SERVER STATUS',
            style: TextStyle(fontSize: 18, color: Color(0xFF9E9E9E)),
          ),
          const SizedBox(height: 8),
          _StatusChip(status: 'ONLINE'),
          const SizedBox(height: 32),
          const Text(
            'Recent Activity',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _RecentBet(
            numbers: [28, 35, 42],
            confidence: 94.2,
            time: '2h ago',
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFF0A0A0F),
      borderRadius: BorderRadius.circular(20),
      border: BorderSide(color: const Color(0xFF6C63FF)),
    ),
    child: Text(
      status,
      style: const TextStyle(color: Color(0xFF6C63FF), fontSize: 12),
    ),
  );
}

class _RecentBet extends StatelessWidget {
  final List<int> numbers;
  final double confidence;
  final String time;
  const _RecentBet({
    required this.numbers,
    required this.confidence,
    required this.time,
  });

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bet placed: ${numbers.join(', ')}',
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Confidence: ${confidence.toStringAsFixed(1)}%',
            style: TextStyle(color: const Color(0xFF9E9E9E), fontSize: 12),
          ),
          Text(
            time,
            style: TextStyle(color: const Color(0xFF9E9E9E), fontSize: 10),
          ),
        ],
      ),
    ),
  );
}