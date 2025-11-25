import 'package:flutter/material.dart';
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class StudyTimerScreen extends StatefulWidget {
  final int duration; // Duration in minutes
  const StudyTimerScreen({super.key, this.duration = 25});

  @override
  State<StudyTimerScreen> createState() => _StudyTimerScreenState();
}

class _StudyTimerScreenState extends State<StudyTimerScreen> {
  Timer? _timer;
  late int _secondsRemaining;
  bool _isRunning = false;
  bool _isBreak = false;
  bool _isPomodoroMode = false; // New: Pomodoro mode toggle
  int _sessionsCompleted = 0;
  late final int _studyDuration;
  final int _breakDuration = 5 * 60; // 5 minutes
  final int _longBreakDuration = 15 * 60; // 15 minutes

  // Alarm and vibration settings
  bool _vibrationEnabled = true;
  bool _alarmEnabled = true;
  String _selectedAlarmSound = 'default';
  late AudioPlayer _audioPlayer;

  @override
  void initState() {
    super.initState();
    _studyDuration = _isPomodoroMode ? 25 * 60 : widget.duration * 60;
    _secondsRemaining = _studyDuration;
    _audioPlayer = AudioPlayer();
    _loadAlarmSettings();
  }

  @override
  void didUpdateWidget(covariant StudyTimerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration && !_isPomodoroMode) {
      _studyDuration = widget.duration * 60;
      _secondsRemaining = _studyDuration;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadAlarmSettings() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final snapshot = await FirebaseDatabase.instance
          .ref()
          .child('users')
          .child(user.uid)
          .child('notificationSettings')
          .get();

      if (snapshot.exists && snapshot.value != null) {
        final settings = Map<String, dynamic>.from(snapshot.value as Map);
        setState(() {
          _vibrationEnabled = settings['vibrationEnabled'] ?? true;
          _alarmEnabled = settings['alarmEnabled'] ?? true;
          _selectedAlarmSound = settings['selectedAlarmSound'] ?? 'default';
        });
      }
    }
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
    } else {
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _updateTimer(),
      );
    }
    setState(() => _isRunning = !_isRunning);
  }

  void _updateTimer() {
    if (_secondsRemaining > 0) {
      setState(() => _secondsRemaining--);
    } else {
      _timer?.cancel();
      _handleSessionComplete();
    }
  }

  Future<void> _handleSessionComplete() async {
    // Play alarm sound and vibrate if enabled
    await _playAlarmAndVibrate();

    setState(() {
      _isRunning = false;
      if (_isBreak) {
        _secondsRemaining = _studyDuration;
        _isBreak = false;
      } else {
        _sessionsCompleted++;
        _isBreak = true;
        _secondsRemaining =
            _sessionsCompleted % 4 == 0 ? _longBreakDuration : _breakDuration;
      }
    });
  }

  Future<void> _playAlarmAndVibrate() async {
    try {
      // Vibration
      if (_vibrationEnabled) {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          Vibration.vibrate(duration: 1000); // 1 second vibration
        }
      }

      // Alarm sound
      if (_alarmEnabled) {
        await _audioPlayer.stop();

        // Different alarm sounds - use correct asset paths (relative to assets/)
        String assetPath;
        switch (_selectedAlarmSound) {
          case 'gentle':
            assetPath = 'sounds/alarm_gentle.mp3';
            break;
          case 'urgent':
            assetPath = 'sounds/alarm_urgent.mp3';
            break;
          case 'bell':
            assetPath = 'sounds/alarm_bell.mp3';
            break;
          default:
            assetPath = 'sounds/alarm_default.mp3';
        }

        // Use AssetSource with the correct path (relative to assets/)
        await _audioPlayer.play(AssetSource(assetPath));
      }
    } catch (e) {
      print('Error playing alarm and vibration: $e');
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _secondsRemaining = _studyDuration;
      _isBreak = false;
    });
  }

  void _togglePomodoroMode() {
    setState(() {
      _isPomodoroMode = !_isPomodoroMode;
      _studyDuration = _isPomodoroMode ? 25 * 60 : widget.duration * 60;
      if (!_isRunning) {
        _secondsRemaining = _studyDuration;
      }
    });
  }

  String _formatTime() {
    final minutes = (_secondsRemaining / 60).floor();
    final seconds = _secondsRemaining % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Timer'),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.primary.withOpacity(0.1),
              theme.colorScheme.surface,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _isBreak ? 'Break Time' : 'Study Time',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Session ${(_sessionsCompleted) + 1}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 40),
              Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.surface,
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withOpacity(0.2),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 280,
                      height: 280,
                      child: CircularProgressIndicator(
                        value: _secondsRemaining /
                            (_isBreak
                                ? (_sessionsCompleted % 4 == 0
                                    ? _longBreakDuration
                                    : _breakDuration)
                                : _studyDuration),
                        strokeWidth: 12,
                        backgroundColor:
                            theme.colorScheme.primary.withOpacity(0.1),
                        color: _isBreak
                            ? theme.colorScheme.secondary
                            : theme.colorScheme.primary,
                      ),
                    ),
                    Text(
                      _formatTime(),
                      style: theme.textTheme.displayLarge?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FloatingActionButton.large(
                    onPressed: _toggleTimer,
                    child: Icon(
                      _isRunning ? Icons.pause : Icons.play_arrow,
                    ),
                  ),
                  const SizedBox(width: 20),
                  FloatingActionButton(
                    onPressed: _resetTimer,
                    child: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Card(
                elevation: 0,
                color: theme.colorScheme.surface.withOpacity(0.8),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Pomodoro Mode',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(width: 8),
                          Switch(
                            value: _isPomodoroMode,
                            onChanged: (value) => _togglePomodoroMode(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Today\'s Progress',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$_sessionsCompleted sessions completed',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
