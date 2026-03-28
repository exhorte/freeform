import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/enums/tool_mode.dart';

/// Événement reçu depuis le service overlay Android natif
class OverlayAction {
  final String action;
  final String mode;
  const OverlayAction({required this.action, required this.mode});
}

/// Callback global pour les actions overlay
typedef OverlayActionCallback = void Function(OverlayAction action);

class OverlayService {
  static const _channel = MethodChannel('com.freeform.app/overlay');

  // Constantes action (doivent correspondre aux constantes Kotlin)
  static const actionCapture   = 'com.freeform.app.ACTION_CAPTURE';
  static const actionRecord    = 'com.freeform.app.ACTION_RECORD';
  static const actionScan      = 'com.freeform.app.ACTION_SCAN';
  static const actionStop      = 'com.freeform.app.ACTION_STOP';

  OverlayActionCallback? onAction;

  OverlayService() {
    // Écoute les appels venant du natif (invokeMethod depuis MainActivity)
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onOverlayAction') {
      final args = Map<String, dynamic>.from(call.arguments as Map);
      final action = OverlayAction(
        action: args['action'] as String? ?? '',
        mode: args['mode'] as String? ?? '',
      );
      onAction?.call(action);
    }
  }

  Future<bool> checkOverlayPermission() async {
    try {
      return await _channel.invokeMethod<bool>('checkOverlayPermission') ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> requestOverlayPermission() async {
    try {
      await _channel.invokeMethod('requestOverlayPermission');
    } on PlatformException catch (e) {
      debugPrint('requestOverlayPermission: ${e.message}');
    }
  }

  Future<bool> startOverlay({required ToolMode toolMode}) async {
    try {
      return await _channel.invokeMethod<bool>('startOverlayService', {
            'toolMode': toolMode.name,
          }) ??
          false;
    } on PlatformException catch (e) {
      debugPrint('startOverlay: ${e.message}');
      return false;
    }
  }

  Future<bool> stopOverlay() async {
    try {
      return await _channel.invokeMethod<bool>('stopOverlayService') ?? false;
    } on PlatformException catch (e) {
      debugPrint('stopOverlay: ${e.message}');
      return false;
    }
  }

  Future<bool> requestMediaProjection() async {
    try {
      return await _channel.invokeMethod<bool>('requestMediaProjection') ?? false;
    } on PlatformException catch (e) {
      debugPrint('requestMediaProjection: ${e.message}');
      return false;
    }
  }

  Future<Map<String, dynamic>> getScreenDimensions() async {
    try {
      final r = await _channel.invokeMapMethod<String, dynamic>('getScreenDimensions');
      return r ?? {'width': 1080, 'height': 1920, 'density': 2.0};
    } on PlatformException {
      return {'width': 1080, 'height': 1920, 'density': 2.0};
    }
  }
}

final overlayServiceProvider = Provider<OverlayService>((ref) => OverlayService());
