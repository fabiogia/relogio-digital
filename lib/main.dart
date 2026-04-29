import 'dart:async';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  // Configura a janela com 'center: true'
  WindowOptions windowOptions = const WindowOptions(
    size: Size(800, 600),
    center: true,
  );

  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
  });

  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: DigitalClockScreen(),
    ),
  );
}

class DigitalClockScreen extends StatefulWidget {
  const DigitalClockScreen({super.key});

  @override
  State<DigitalClockScreen> createState() => _DigitalClockScreenState();
}

class _DigitalClockScreenState extends State<DigitalClockScreen> {
  late Stream<DateTime> _clockStream;
  Timer? _hideTimer;

  Color _selectedColor = Colors.greenAccent;
  final Color _bgColor = Colors.black;
  double _brightness = 1.0;
  double _fontSizeFactor = 0.85;
  bool _showControls = false;

  final List<Color> _colorPalette = [
    Colors.greenAccent,
    Colors.redAccent,
    Colors.blueAccent,
    Colors.amberAccent,
    Colors.purpleAccent,
    Colors.white,
    Colors.orangeAccent,
  ];

  @override
  void initState() {
    super.initState();
    _clockStream = Stream.periodic(
      const Duration(seconds: 1),
      (_) => DateTime.now(),
    );
  }

  void _resetHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showControls = false);
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _resetHideTimer();
  }

  void _showColorPicker() {
    _resetHideTimer();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        height: 120,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _colorPalette.length,
          itemBuilder: (context, index) => GestureDetector(
            onTap: () {
              setState(() => _selectedColor = _colorPalette[index]);
              Navigator.pop(context);
              _resetHideTimer();
            },
            child: Container(
              width: 50,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: _colorPalette[index],
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color currentColor = Color.lerp(
      _bgColor,
      _selectedColor,
      _brightness,
    )!;
    final Size screenSize = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: _bgColor,
      body: Stack(
        children: [
          // 1. RELÓGIO CENTRALIZADO COM CORREÇÃO DE OFFSET
          Center(
            child: SizedBox(
              width: screenSize.width * _fontSizeFactor,
              height: screenSize.height * _fontSizeFactor,
              child: FittedBox(
                fit: BoxFit.contain,
                child: Transform.translate(
                  offset: const Offset(
                    0,
                    -30,
                  ), // Ajuste fino para subir a fonte
                  child: StreamBuilder<DateTime>(
                    stream: _clockStream,
                    builder: (context, snapshot) {
                      final now = snapshot.data ?? DateTime.now();
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _digit(
                            now.hour.toString().padLeft(2, '0'),
                            currentColor,
                          ),
                          _digit(
                            ":",
                            now.second % 2 == 0 ? currentColor : _bgColor,
                          ),
                          _digit(
                            now.minute.toString().padLeft(2, '0'),
                            currentColor,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),

          // 2. CONTROLES ANIMADOS
          AnimatedOpacity(
            opacity: _showControls ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 500),
            child: IgnorePointer(
              ignoring: !_showControls,
              child: Stack(
                children: [
                  // SLIDER DE BRILHO (VERTICAL + ÍCONES)
                  Positioned(
                    right: 15,
                    top: screenSize.height * 0.25,
                    bottom: screenSize.height * 0.25,
                    child: Column(
                      children: [
                        Icon(
                          Icons.brightness_high,
                          color: _selectedColor,
                          size: 20,
                        ),
                        Expanded(
                          child: RotatedBox(
                            quarterTurns: 3,
                            child: Slider(
                              value: _brightness,
                              activeColor: _selectedColor,
                              onChanged: (v) {
                                setState(() => _brightness = v);
                                _resetHideTimer();
                              },
                            ),
                          ),
                        ),
                        Icon(
                          Icons.brightness_low,
                          color: _selectedColor.withOpacity(0.3),
                          size: 20,
                        ),
                      ],
                    ),
                  ),

                  // SLIDER DE TAMANHO (HORIZONTAL + ÍCONES A/A)
                  Positioned(
                    bottom: 80,
                    left: screenSize.width * 0.2,
                    right: screenSize.width * 0.2,
                    child: Row(
                      children: [
                        Text(
                          "A",
                          style: TextStyle(color: _selectedColor, fontSize: 14),
                        ),
                        Expanded(
                          child: Slider(
                            value: _fontSizeFactor,
                            min: 0.1,
                            max: 0.95,
                            activeColor: _selectedColor,
                            onChanged: (v) {
                              setState(() => _fontSizeFactor = v);
                              _resetHideTimer();
                            },
                          ),
                        ),
                        Text(
                          "A",
                          style: TextStyle(
                            color: _selectedColor,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // BOTÃO DE COR
                  Positioned(
                    left: 75,
                    bottom: 20,
                    child: FloatingActionButton(
                      mini: true,
                      backgroundColor: _selectedColor,
                      onPressed: _showColorPicker,
                      child: const Icon(
                        Icons.palette,
                        color: Colors.black,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. BOTÃO DE ENGRENAGEM
          Positioned(
            left: 20,
            bottom: 20,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.white10,
              onPressed: _toggleControls,
              child: const Icon(Icons.settings, color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  Widget _digit(String text, Color color) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'QuartzMS',
        fontSize: 300,
        color: color,
        height: 1.0,
        shadows: [
          Shadow(
            blurRadius: 20 * _brightness,
            color: color.withOpacity(0.5 * _brightness),
          ),
        ],
      ),
    );
  }
}
