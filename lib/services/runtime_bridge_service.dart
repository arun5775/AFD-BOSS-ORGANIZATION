import 'dart:async';
import 'package:flutter/services.dart';

class RuntimeBridgeService {
  static const MethodChannel _channel = MethodChannel('tkg_nexus/runtime');

  final StreamController<void> _stopRequestedController =
      StreamController<void>.broadcast();
  final StreamController<void> _runtimeEndedController =
      StreamController<void>.broadcast();

  Stream<void> get onStopRequested => _stopRequestedController.stream;
  Stream<void> get onRuntimeEnded => _runtimeEndedController.stream;

  RuntimeBridgeService() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'stopBotRequested':
        _stopRequestedController.add(null);
        break;
      case 'runtimeEnded':
        _runtimeEndedController.add(null);
        break;
      default:
        break;
    }
  }

  Future<void> startForeground({
    required String intervalKey,
    required String statusText,
  }) async {
    await _channel.invokeMethod('startForeground', {
      'interval': intervalKey,
      'status': statusText,
    });
  }

  Future<void> updateStatus(String statusText) async {
    await _channel.invokeMethod('updateStatus', {
      'status': statusText,
    });
  }

  Future<void> stopForeground() async {
    await _channel.invokeMethod('stopForeground');
  }

  Future<void> requestBotStop() async {
    await _channel.invokeMethod('requestBotStop');
  }

  void dispose() {
    _stopRequestedController.close();
    _runtimeEndedController.close();
  }
}
