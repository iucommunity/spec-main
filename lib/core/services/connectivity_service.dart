import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

class ConnectivityService {
  ConnectivityService._();
  static final ConnectivityService _instance = ConnectivityService._();
  static ConnectivityService get instance => _instance;

  final ValueNotifier<bool> isOnline = ValueNotifier(true);
  StreamSubscription<List<ConnectivityResult>>? _sub;

  Future<void> init() async {
    final result = await Connectivity().checkConnectivity();
    isOnline.value = !result.contains(ConnectivityResult.none);
    _sub = Connectivity().onConnectivityChanged.listen((result) {
      isOnline.value = !result.contains(ConnectivityResult.none);
    });
  }

  void dispose() {
    _sub?.cancel();
  }

  /// Returns true if online. If offline, shows an alert and returns false.
  static bool checkAndAlert(BuildContext context) {
    if (_instance.isOnline.value) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No internet connection. Please try again later.'),
        duration: Duration(seconds: 2),
      ),
    );
    return false;
  }
}
