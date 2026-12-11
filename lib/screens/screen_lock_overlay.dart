import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/design_system.dart';
import '../core/language_manager.dart';
import '../services/screen_lock.dart';

/// Lies over the whole app while [ScreenLock] is locked: swallows every tap
/// (tabs, start/stop, back). Unlocking needs the lock held for 2 seconds,
/// shown by a filling ring. Port of the iOS `ScreenLockOverlay`.
class ScreenLockOverlay extends StatefulWidget {
  const ScreenLockOverlay({super.key});

  static const Duration holdDuration = Duration(seconds: 2);

  @override
  State<ScreenLockOverlay> createState() => _ScreenLockOverlayState();
}

class _ScreenLockOverlayState extends State<ScreenLockOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: ScreenLockOverlay.holdDuration,
  )..addStatusListener(_onHoldStatus);

  bool _showHint = false;
  Timer? _hideHint;

  @override
  void dispose() {
    _hold.dispose();
    _hideHint?.cancel();
    super.dispose();
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      HapticFeedback.heavyImpact();
      context.read<ScreenLock>().unlock();
    }
  }

  void _startHold() => _hold.forward(from: 0);

  void _endHold() {
    if (!mounted || _hold.isCompleted) return;
    _hold.animateBack(0, duration: const Duration(milliseconds: 200));
    _flashHint();
  }

  void _flashHint() {
    setState(() => _showHint = true);
    _hideHint?.cancel();
    _hideHint = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showHint = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final Translations t = context.watch<LanguageManager>().t;

    // Sits outside the Scaffold: Material gives the text its normal style
    // (without it Flutter draws the yellow "missing Material" underline).
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: <Widget>[
          // Catches every tap, including the bottom tab bar.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _flashHint,
              child: const SizedBox.expand(),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _unlockButton(t),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: AnimatedOpacity(
                      opacity: _showHint ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: _hint(t),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _unlockButton(Translations t) {
    return Semantics(
      button: true,
      label: t.lockHint,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _startHold(),
        onTapUp: (_) => _endHold(),
        onTapCancel: _endHold,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: DS.accent,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.expand(),
              ),
              Padding(
                padding: const EdgeInsets.all(2),
                child: AnimatedBuilder(
                  animation: _hold,
                  builder: (BuildContext context, _) =>
                      CircularProgressIndicator(
                        value: _hold.value,
                        strokeWidth: 3,
                        strokeCap: StrokeCap.round,
                        color: Colors.white,
                        backgroundColor: Colors.transparent,
                      ),
                ),
              ),
              const Icon(Icons.lock, color: Colors.white, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hint(Translations t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.75),
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.lock, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              t.lockHint,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
