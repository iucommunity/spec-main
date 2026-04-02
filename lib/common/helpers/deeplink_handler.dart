import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:reown_appkit/modal/i_appkit_modal_impl.dart';

class DeepLinkHandler {
  static const _methodChannel = MethodChannel(
    'com.spectraven.app/methods',
  );
  static const _eventChannel = EventChannel(
    'com.spectraven.app/events',
  );
  static final waiting = ValueNotifier<bool>(false);
  static late IReownAppKitModal _appKitModal;
  static StreamSubscription<dynamic>? _eventSubscription;

  static void initListener() {
    if (kIsWeb) return;
    try {
      _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
            _onLink,
            onError: _onError,
          );
    } catch (e) {
      debugPrint('[SampleDapp] checkInitialLink $e');
    }
  }

  static void dispose() {
    _eventSubscription?.cancel();
  }

  static void init(IReownAppKitModal appKitModal) {
    if (kIsWeb) return;
    _appKitModal = appKitModal;
  }

  static void checkInitialLink() async {
    if (kIsWeb) return;
    try {
      _methodChannel.invokeMethod('initialLink');
    } catch (e) {
      debugPrint('[SampleDapp] checkInitialLink $e');
    }
  }

  static Uri get nativeUri =>
      Uri.parse(_appKitModal.appKit!.metadata.redirect?.native ?? '');
  static Uri get universalUri =>
      Uri.parse(_appKitModal.appKit!.metadata.redirect?.universal ?? '');
  static String get host => universalUri.host;

  static void _onLink(dynamic link) async {
    debugPrint('[SampleDapp] _onLink $link');
    if (link == null) return;
    final handled = await _appKitModal.dispatchEnvelope(link);
    if (!handled) {
      debugPrint('[SampleDapp] _onLink not handled by AppKit');
    }
  }

  static void _onError(dynamic error) {
    debugPrint('[SampleDapp] _onError $error');
    waiting.value = false;
  }
}