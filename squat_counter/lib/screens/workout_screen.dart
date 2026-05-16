import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'summary_screen.dart';

class WorkoutScreen extends StatefulWidget {
  final int repsPerSet;
  final int totalSets;

  const WorkoutScreen({
    super.key,
    required this.repsPerSet,
    required this.totalSets,
  });

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen>
    with TickerProviderStateMixin {
  // Contadores
  int _currentReps = 0;
  int _currentSet = 1;

  // Estado do sensor
  StreamSubscription? _accelSubscription;
  double _lastY = 0;
  bool _isDown = false;
  bool _canCount = true;

  // Threshold de detecção
  static const double _downThreshold = 12.0;
  static const double _upThreshold = 8.5;

  // Animação do anel de progresso
  late AnimationController _pulseController;
  bool _justCounted = false;

  // Pausa entre séries
  bool _isResting = false;
  int _restSeconds = 0;
  Timer? _restTimer;

  // Tempo de treino
  late DateTime _startTime;
  Timer? _workoutTimer;
  int _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _startAccelerometer();
    _startWorkoutTimer();
  }

  void _startWorkoutTimer() {
    _workoutTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
  }

  void _startAccelerometer() {
    _accelSubscription = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen((AccelerometerEvent event) {
      if (_isResting) return;
      _processAccelerometer(event.y);
    });
  }

  void _processAccelerometer(double y) {
    // Agachamento: o usuário segura o celular verticalmente.
    // Ao descer, o eixo Y aumenta (celular inclina para frente).
    // Ao subir, Y volta ao valor normal.
    
    if (!_isDown && y > _downThreshold && _canCount) {
      setState(() => _isDown = true);
    } else if (_isDown && y < _upThreshold) {
      // Completou um agachamento
      setState(() {
        _isDown = false;
        _justCounted = true;
        _currentReps++;
      });

      // Feedback visual
      _pulseController.forward().then((_) => _pulseController.reverse());
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) setState(() => _justCounted = false);
      });

      // Cooldown para evitar contagem dupla
      _canCount = false;
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _canCount = true);
      });

      // Verificar fim de série
      if (_currentReps >= widget.repsPerSet) {
        _onSetComplete();
      }
    }

    _lastY = y;
  }

  void _onSetComplete() {
    if (_currentSet >= widget.totalSets) {
      // Treino completo!
      _finishWorkout();
    } else {
      // Próxima série após descanso
      _startRest();
    }
  }

  void _startRest() {
    setState(() {
      _isResting = true;
      _restSeconds = 30;
    });

    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _restSeconds--);
      if (_restSeconds <= 0) {
        timer.cancel();
        _nextSet();
      }
    });
  }

  void _skipRest() {
    _restTimer?.cancel();
    _nextSet();
  }

  void _nextSet() {
    setState(() {
      _currentSet++;
      _currentReps = 0;
      _isResting = false;
      _isDown = false;
    });
  }

  void _finishWorkout() {
    _accelSubscription?.cancel();
    _workoutTimer?.cancel();

    final duration = DateTime.now().difference(_startTime);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryScreen(
          totalSets: widget.totalSets,
          repsPerSet: widget.repsPerSet,
          duration: duration,
        ),
      ),
    );
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _accelSubscription?.cancel();
    _restTimer?.cancel();
    _workoutTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double progress = _currentReps / widget.repsPerSet;

    return Scaffold(
      body: SafeArea(
        child: _isResting ? _buildRestScreen() : _buildWorkoutScreen(progress),
      ),
    );
  }

  Widget _buildWorkoutScreen(double progress) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          // Top bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => _showExitDialog(),
                child: const Icon(Icons.close, color: Colors.white54),
              ),
              Text(
                '⏱ ${_formatTime(_elapsedSeconds)}',
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Série atual
          Text(
            'Série $_currentSet de ${widget.totalSets}',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 8),

          // Indicadores de séries
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.totalSets, (i) {
              bool done = i < _currentSet - 1;
              bool current = i == _currentSet - 1;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: current ? 24 : 10,
                height: 10,
                decoration: BoxDecoration(
                  color: done
                      ? const Color(0xFF6C63FF)
                      : current
                          ? Colors.white
                          : Colors.white24,
                  borderRadius: BorderRadius.circular(5),
                ),
              );
            }),
          ),

          const SizedBox(height: 40),

          // Anel de progresso principal
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              final scale = 1.0 + _pulseController.value * 0.05;
              return Transform.scale(
                scale: scale,
                child: child,
              );
            },
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 220,
                  height: 220,
                  child: CircularProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    strokeWidth: 12,
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _justCounted
                          ? Colors.greenAccent
                          : const Color(0xFF6C63FF),
                    ),
                  ),
                ),
                Column(
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: TextStyle(
                        fontSize: _justCounted ? 80 : 72,
                        fontWeight: FontWeight.bold,
                        color: _justCounted ? Colors.greenAccent : Colors.white,
                      ),
                      child: Text('$_currentReps'),
                    ),
                    Text(
                      'de ${widget.repsPerSet}',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Status do movimento
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: _isDown
                  ? Colors.orangeAccent.withOpacity(0.2)
                  : Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: _isDown
                    ? Colors.orangeAccent.withOpacity(0.5)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isDown ? Icons.arrow_downward : Icons.arrow_upward,
                  color: _isDown ? Colors.orangeAccent : Colors.white38,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  _isDown ? 'Posição baixa detectada' : 'Aguardando movimento...',
                  style: TextStyle(
                    color: _isDown ? Colors.orangeAccent : Colors.white38,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Instrução
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                Icon(Icons.smartphone, color: Colors.white38, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Segure o celular na frente do corpo.\nAgache e levante para contar.',
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildRestScreen() {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.hourglass_bottom_rounded,
            color: Color(0xFF6C63FF),
            size: 64,
          ),
          const SizedBox(height: 20),
          const Text(
            'Descanse!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Série ${_currentSet} de ${widget.totalSets} concluída ✓',
            style: const TextStyle(color: Colors.white54, fontSize: 16),
          ),
          const SizedBox(height: 48),

          // Countdown
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 160,
                height: 160,
                child: CircularProgressIndicator(
                  value: _restSeconds / 30,
                  strokeWidth: 10,
                  backgroundColor: Colors.white10,
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF6C63FF)),
                ),
              ),
              Column(
                children: [
                  Text(
                    '$_restSeconds',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 56,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'segundos',
                    style: TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 48),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF6C63FF)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _skipRest,
              child: const Text(
                'Pular descanso',
                style: TextStyle(color: Color(0xFF6C63FF), fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        title: const Text('Sair do treino?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Seu progresso será perdido.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continuar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Sair', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}
