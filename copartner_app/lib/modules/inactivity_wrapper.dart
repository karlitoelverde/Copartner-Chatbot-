// lib/inactivity_wrapper.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:copartner/modules/login/login_screen.dart';

/// Wraps its entire subtree and resets a timer on any pointer event.
/// If no interaction is detected for [timeoutDuration] (default 5 minutes),
/// the local session is cleared and the user is redirected to LoginScreen.
class InactivityWrapper extends StatefulWidget {
  final Widget child;
  final Duration timeoutDuration;

  const InactivityWrapper({
    Key? key,
    required this.child,
    this.timeoutDuration = const Duration(minutes: 5),
  }) : super(key: key);

  @override
  _InactivityWrapperState createState() => _InactivityWrapperState();

  /// Wrap your app in main.dart:
  ///
  /// runApp(
  ///   InactivityWrapper.wrap(
  ///     MyApp(),
  ///     timeout: Duration(minutes: 5),
  ///   ),
  /// );
  static Widget wrap(Widget app,
          {Duration timeout = const Duration(minutes: 5)}) =>
      InactivityWrapper(child: app, timeoutDuration: timeout);
}

class _InactivityWrapperState extends State<InactivityWrapper> {
  Timer? _inactivityTimer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _cancelTimer();
    _inactivityTimer = Timer(widget.timeoutDuration, _handleTimeout);
  }

  void _cancelTimer() {
    if (_inactivityTimer?.isActive ?? false) {
      _inactivityTimer!.cancel();
    }
  }

  Future<void> _handleTimeout() async {
    // 1) Clear any locally-stored session data
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    // 2) Navigate to LoginScreen, clearing the entire stack
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  /// Resets the timer on any pointer event.
  void _onUserInteraction(PointerEvent event) => _startTimer();

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onUserInteraction,
      onPointerMove: _onUserInteraction,
      onPointerUp: _onUserInteraction,
      onPointerCancel: _onUserInteraction,
      onPointerHover: _onUserInteraction,
      child: widget.child,
    );
  }
}