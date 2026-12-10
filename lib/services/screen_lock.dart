import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Screen lock for outdoor workouts (rain, sweaty fingers): while locked,
/// [ScreenLockOverlay] swallows every tap in the app and the system bars are
/// hidden (immersive sticky), so leaving the app needs two edge swipes.
/// Port of the iOS `ScreenLock`.
class ScreenLock extends ChangeNotifier {
  bool _isLocked = false;

  bool get isLocked => _isLocked;

  void lock() {
    if (_isLocked) return;
    _isLocked = true;
    HapticFeedback.mediumImpact();
    // Bars hidden: an edge swipe only shows them, a second one leaves the app.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    notifyListeners();
  }

  void unlock() {
    if (!_isLocked) return;
    _isLocked = false;
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    notifyListeners();
  }
}
