import 'dart:io';

/// Helper class to detect platform-specific conditions
class PlatformHelper {
  static bool? _isSimulator;

  /// Check if running on iOS simulator
  /// FFmpeg Kit doesn't support iOS simulator, so we need to skip FFmpeg operations
  static bool get isIOSSimulator {
    if (_isSimulator != null) return _isSimulator!;

    if (!Platform.isIOS) {
      _isSimulator = false;
      return false;
    }

    // On iOS simulator, the environment contains SIMULATOR_DEVICE_NAME
    // or we can check if it's an x86_64/arm64 simulator build
    final env = Platform.environment;
    _isSimulator = env.containsKey('SIMULATOR_DEVICE_NAME') ||
        env.containsKey('SIMULATOR_HOST_HOME');

    return _isSimulator!;
  }

  /// Check if FFmpeg is available (not on iOS simulator)
  static bool get isFFmpegAvailable {
    // FFmpeg is available on real devices and Android, but not on iOS simulator
    if (Platform.isIOS) {
      return !isIOSSimulator;
    }
    return true;
  }
}
