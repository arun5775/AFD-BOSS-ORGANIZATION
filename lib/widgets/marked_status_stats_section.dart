import 'package:flutter/material.dart';

class MarkedStatusStatsSection extends StatelessWidget {
  final String latestStatus;
  final String period;
  final String signal;
  final double stake;
  final int totalBets;
  final int wins;
  final double profit;

  const MarkedStatusStatsSection({
    super.key,
    this.latestStatus = 'READY • STANDBY',
    this.period = '----',
    this.signal = 'STANDBY',
    this.stake = 100,
    this.totalBets = 0,
    this.wins = 0,
    this.profit = 0,
  });

  String _num(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1424),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ENGINE TELEMETRY',
            style: TextStyle(
              color: Color(0xFF38BDF8),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Latest Status: $latestStatus',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Period: $period • Signal: $signal • Stake: ₹${_num(stake)}',
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            'Total Bets: $totalBets • Wins: $wins • Profit: ₹${_num(profit)}',
            style: const TextStyle(
              color: Color(0xFF4ADE80),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
