import 'package:flutter/material.dart';

class ConfigBoxValues {
  final String intervalKey;
  final double baseStake;
  final double multiplier;
  final int maxSteps;
  final bool lockMarketDuringRun;

  const ConfigBoxValues({
    required this.intervalKey,
    required this.baseStake,
    required this.multiplier,
    required this.maxSteps,
    required this.lockMarketDuringRun,
  });

  Map<String, dynamic> toMap() => {
        'intervalKey': intervalKey,
        'baseStake': baseStake,
        'multiplier': multiplier,
        'maxSteps': maxSteps,
        'lockMarketDuringRun': lockMarketDuringRun,
      };
}

class ConfigBoxWidget extends StatefulWidget {
  final ValueChanged<ConfigBoxValues>? onChanged;
  final ConfigBoxValues initial;

  const ConfigBoxWidget({
    super.key,
    this.onChanged,
    this.initial = const ConfigBoxValues(
      intervalKey: 'wingo30sec',
      baseStake: 10.0,
      multiplier: 2.0,
      maxSteps: 5,
      lockMarketDuringRun: true,
    ),
  });

  @override
  State<ConfigBoxWidget> createState() => _ConfigBoxWidgetState();
}

class _ConfigBoxWidgetState extends State<ConfigBoxWidget> {
  late String _intervalKey;
  late final TextEditingController _stakeCtrl;
  late final TextEditingController _multCtrl;
  late final TextEditingController _stepsCtrl;
  late bool _lockMarket;

  @override
  void initState() {
    super.initState();
    _intervalKey = widget.initial.intervalKey;
    _stakeCtrl = TextEditingController(text: widget.initial.baseStake.toString());
    _multCtrl = TextEditingController(text: widget.initial.multiplier.toString());
    _stepsCtrl = TextEditingController(text: widget.initial.maxSteps.toString());
    _lockMarket = widget.initial.lockMarketDuringRun;
  }

  ConfigBoxValues _currentValues() => ConfigBoxValues(
        intervalKey: _intervalKey,
        baseStake: double.tryParse(_stakeCtrl.text.trim()) ?? 10.0,
        multiplier: double.tryParse(_multCtrl.text.trim()) ?? 2.0,
        maxSteps: int.tryParse(_stepsCtrl.text.trim()) ?? 5,
        lockMarketDuringRun: _lockMarket,
      );

  void _notify() {
    widget.onChanged?.call(_currentValues());
  }

  @override
  void dispose() {
    _stakeCtrl.dispose();
    _multCtrl.dispose();
    _stepsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Config Box', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _intervalKey,
              decoration: const InputDecoration(labelText: 'Interval', isDense: true),
              items: const [
                DropdownMenuItem(value: 'wingo30sec', child: Text('WinGo 30s')),
                DropdownMenuItem(value: 'wingo1min', child: Text('WinGo 1m')),
                DropdownMenuItem(value: 'wingo3min', child: Text('WinGo 3m')),
                DropdownMenuItem(value: 'wingo5min', child: Text('WinGo 5m')),
              ],
              onChanged: (val) {
                if (val == null) return;
                setState(() => _intervalKey = val);
                _notify();
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _stakeCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Base Stake', isDense: true),
                    onChanged: (_) => _notify(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _multCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Multiplier', isDense: true),
                    onChanged: (_) => _notify(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _stepsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max Steps', isDense: true),
                    onChanged: (_) => _notify(),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Lock Market During Run'),
              value: _lockMarket,
              onChanged: (v) {
                setState(() => _lockMarket = v);
                _notify();
              },
            ),
          ],
        ),
      ),
    );
  }
}
