import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'game/flappy_game.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FlappyBirdApp());
}

class FlappyBirdApp extends StatelessWidget {
  const FlappyBirdApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flappy Bird',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF248A54)),
        useMaterial3: true,
      ),
      home: const FlappyScreen(),
    );
  }
}

class FlappyScreen extends StatefulWidget {
  const FlappyScreen({super.key});

  @override
  State<FlappyScreen> createState() => _FlappyScreenState();
}

class _FlappyScreenState extends State<FlappyScreen> {
  late final FlappyGame _game;
  double _volume = 0.7;
  bool _soundEnabled = true;
  bool _gameRefreshPending = false;

  @override
  void initState() {
    super.initState();
    _game = FlappyGame(onStateChanged: _scheduleGameRefresh);
  }

  void _scheduleGameRefresh(GameState _) {
    if (!mounted || _gameRefreshPending) return;
    _gameRefreshPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _gameRefreshPending = false;
      if (mounted) setState(() {});
    });
  }

  void _changeVolume(double amount) {
    setState(() {
      _volume = (_volume + amount).clamp(0.0, 1.0).toDouble();
      _game.soundVolume = _volume;
    });
  }

  void _toggleSound() {
    setState(() {
      _soundEnabled = !_soundEnabled;
      _game.setSoundEnabled(_soundEnabled);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = _game.state;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          GameWidget<FlappyGame>(game: _game),
          if (state == GameState.menu)
            _FrontScreen(
              bestScore: _game.bestScore,
              volume: _volume,
              soundEnabled: _soundEnabled,
              onVolumeChange: _changeVolume,
              onSoundToggle: _toggleSound,
              onPlay: _game.openGame,
            ),
          if (state == GameState.ready)
            IgnorePointer(
              child: SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 30),
                    child: _label('Tap to flap'),
                  ),
                ),
              ),
            ),
          if (state == GameState.playing)
            SafeArea(
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: _label('${_game.score}'),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: IconButton.filledTonal(
                      tooltip: 'Pause game',
                      onPressed: _game.pauseGame,
                      icon: const Icon(Icons.pause_rounded),
                    ),
                  ),
                ],
              ),
            ),
          if (state == GameState.paused)
            _PauseCard(
              onResume: _game.resumeGame,
              onHome: _game.returnToMenu,
            ),
          if (state == GameState.countdown)
            ColoredBox(
              color: const Color(0x550E3040),
              child: Center(
                child: Text(
                  '${_game.resumeCountdown}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 96,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(blurRadius: 14, color: Colors.black54)],
                  ),
                ),
              ),
            ),
          if (state == GameState.gameOver)
            _GameOverCard(
              score: _game.score,
              bestScore: _game.bestScore,
              onRetry: _game.retry,
              onHome: () => _game.returnToMenu(),
            ),
        ],
      ),
    );
  }
}

Widget _label(String value) => Text(
      value,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 24,
        fontWeight: FontWeight.w800,
        shadows: [Shadow(blurRadius: 5, color: Colors.black54)],
      ),
    );

class _FrontScreen extends StatelessWidget {
  const _FrontScreen({
    required this.bestScore,
    required this.volume,
    required this.soundEnabled,
    required this.onVolumeChange,
    required this.onSoundToggle,
    required this.onPlay,
  });

  final int bestScore;
  final double volume;
  final bool soundEnabled;
  final ValueChanged<double> onVolumeChange;
  final VoidCallback onSoundToggle;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0x990E3040),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: _Panel(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🐦',
                        style: TextStyle(fontSize: 68, height: 1.1)),
                    const SizedBox(height: 8),
                    const Text(
                      'FLAPPY BIRD',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: Color(0xFF234C37),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('BEST  $bestScore',
                        style: const TextStyle(
                          color: Color(0xFF557264),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        )),
                    const SizedBox(height: 22),
                    _PrimaryButton(label: 'PLAY', onPressed: onPlay),
                    const SizedBox(height: 22),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('SETTINGS',
                          style: TextStyle(
                            color: Color(0xFF557264),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          )),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          visualDensity: VisualDensity.compact,
                          tooltip:
                              soundEnabled ? 'Disable sound' : 'Enable sound',
                          onPressed: onSoundToggle,
                          icon: Icon(soundEnabled
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text('Sound volume',
                              style: TextStyle(
                                  color: Color(0xFF284838),
                                  fontWeight: FontWeight.w600)),
                        ),
                        _VolumeButton(
                            label: '−', onPressed: () => onVolumeChange(-0.1)),
                        SizedBox(
                          width: 48,
                          child: Text('${(volume * 100).round()}%',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Color(0xFF284838),
                                  fontWeight: FontWeight.w700)),
                        ),
                        _VolumeButton(
                            label: '+', onPressed: () => onVolumeChange(0.1)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GameOverCard extends StatelessWidget {
  const _GameOverCard({
    required this.score,
    required this.bestScore,
    required this.onRetry,
    required this.onHome,
  });

  final int score;
  final int bestScore;
  final VoidCallback onRetry;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0x990E3040),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.82, end: 1),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) => Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: ((scale - 0.82) / 0.18).clamp(0, 1).toDouble(),
              child: child,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: _Panel(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('GAME OVER',
                      style: TextStyle(
                        color: Color(0xFF234C37),
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      )),
                  const SizedBox(height: 14),
                  Text('Score  $score',
                      style: const TextStyle(
                          fontSize: 18,
                          color: Color(0xFF284838),
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('Best  $bestScore',
                      style: const TextStyle(color: Color(0xFF557264))),
                  const SizedBox(height: 22),
                  _PrimaryButton(label: 'PLAY AGAIN', onPressed: onRetry),
                  const SizedBox(height: 10),
                  TextButton(onPressed: onHome, child: const Text('HOME')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PauseCard extends StatelessWidget {
  const _PauseCard({required this.onResume, required this.onHome});

  final VoidCallback onResume;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0x990E3040),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: _Panel(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('PAUSED',
                      style: TextStyle(
                        color: Color(0xFF234C37),
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      )),
                  const SizedBox(height: 22),
                  _PrimaryButton(label: 'RESUME', onPressed: onResume),
                  const SizedBox(height: 10),
                  TextButton(onPressed: onHome, child: const Text('HOME')),
                ],
              ),
            ),
          ),
        ),
      );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F3DF),
          borderRadius: BorderRadius.circular(24),
          border:
              Border.all(color: Colors.white.withValues(alpha: 0.8), width: 2),
          boxShadow: const [
            BoxShadow(
                color: Color(0x550A2735),
                blurRadius: 24,
                offset: Offset(0, 12)),
          ],
        ),
        child: child,
      );
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 54,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF39A85E),
            foregroundColor: Colors.white,
            textStyle:
                const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: onPressed,
          child: Text(label),
        ),
      );
}

class _VolumeButton extends StatelessWidget {
  const _VolumeButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
        visualDensity: VisualDensity.compact,
        onPressed: onPressed,
        icon: Text(label, style: const TextStyle(fontSize: 20, height: 1)),
      );
}
