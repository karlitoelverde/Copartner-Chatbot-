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

class _InactivityWrapperState extends State<InactivityWrapper> with WidgetsBindingObserver {
  Timer? _inactivityTimer;
  DateTime? _lastInteraction;
  bool _isInForeground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastInteraction = DateTime.now();
    _startTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _isInForeground = true;
      // Check if timeout occurred while in background
      final now = DateTime.now();
      if (_lastInteraction != null && 
          now.difference(_lastInteraction!) > widget.timeoutDuration) {
        _handleTimeout();
      } else {
        _startTimer();
      }
    } else if (state == AppLifecycleState.paused) {
      _isInForeground = false;
      _cancelTimer();
    }
  }

  void _startTimer() {
    _cancelTimer();
    _inactivityTimer = Timer(widget.timeoutDuration, () {
      if (_isInForeground) {
        _handleTimeout();
      }
    });
  }

  void _cancelTimer() {
    if (_inactivityTimer?.isActive ?? false) {
      _inactivityTimer!.cancel();
    }
  }

  Future<void> _handleTimeout() async {
    // Only proceed if we haven't handled a timeout recently
    if (_lastInteraction != null && 
        DateTime.now().difference(_lastInteraction!) < const Duration(seconds: 1)) {
      return;
    }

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
  void _onUserInteraction(PointerEvent event) {
    _lastInteraction = DateTime.now();
    if (_isInForeground) {
      _startTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onUserInteraction,
      onPointerMove: _onUserInteraction,
      onPointerUp: _onUserInteraction,
      child: widget.child,
    );
  }
}