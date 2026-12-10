import 'package:flutter/material.dart';

class MarkedProfileConfigSection extends StatefulWidget {
  final VoidCallback? onOpenPredictionPanel;
  final ValueChanged<Map<String, dynamic>>? onConfigChanged;

  const MarkedProfileConfigSection({
    super.key,
    this.onOpenPredictionPanel,
    this.onConfigChanged,
  });

  @override
  State<MarkedProfileConfigSection> createState() =>
      _MarkedProfileConfigSectionState();
}

class _MarkedProfileConfigSectionState
    extends State<MarkedProfileConfigSection> {
  String _interval = 'WinGo 30s';
  bool _lockMarketDuringRun = true;
  final TextEditingController _baseStakeCtrl =
      TextEditingController(text: '100.0');
  final TextEditingController _multiplierCtrl =
      TextEditingController(text: '1.5');
  final TextEditingController _maxStepsCtrl = TextEditingController(text: '5');

  @override
  void dispose() {
    _baseStakeCtrl.dispose();
    _multiplierCtrl.dispose();
    _maxStepsCtrl.dispose();
    super.dispose();
  }

  void _notify() {
    widget.onConfigChanged?.call({
      'interval': _interval,
      'baseStake': double.tryParse(_baseStakeCtrl.text.trim()) ?? 100.0,
      'multiplier': double.tryParse(_multiplierCtrl.text.trim()) ?? 1.5,
      'maxSteps': int.tryParse(_maxStepsCtrl.text.trim()) ?? 5,
      'lockMarketDuringRun': _lockMarketDuringRun,
    });
  }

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
            'ENGINE CONFIG',
            style: TextStyle(
              color: Color(0xFF38BDF8),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF14131D),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF272438)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Config Box',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Interval',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                ),
                DropdownButtonFormField<String>(
                  value: _interval,
                  dropdownColor: const Color(0xFF1B1928),
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  items: const [
                    DropdownMenuItem(value: 'WinGo 30s', child: Text('WinGo 30s')),
                    DropdownMenuItem(value: 'WinGo 1m', child: Text('WinGo 1m')),
                    DropdownMenuItem(value: 'WinGo 3m', child: Text('WinGo 3m')),
                    DropdownMenuItem(value: 'WinGo 5m', child: Text('WinGo 5m')),
                  ],
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() => _interval = val);
                    _notify();
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _field('Base Stake', _baseStakeCtrl)),
                    const SizedBox(width: 10),
                    Expanded(child: _field('Multiplier', _multiplierCtrl)),
                    const SizedBox(width: 10),
                    Expanded(child: _field('Max Steps', _maxStepsCtrl)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Lock Market During Run',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    Switch(
                      value: _lockMarketDuringRun,
                      onChanged: (val) {
                        setState(() => _lockMarketDuringRun = val);
                        _notify();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFF334155)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: widget.onOpenPredictionPanel,
            icon: const Icon(Icons.auto_awesome, size: 18),
            label: const Text('Open Prediction Panel'),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
        ),
        TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          onChanged: (_) => _notify(),
          decoration: const InputDecoration(
            isDense: true,
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF475569)),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF38BDF8)),
            ),
          ),
        ),
      ],
    );
  }
}
