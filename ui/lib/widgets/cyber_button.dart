import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:math' as math;
import '../core/theme.dart';

class CyberButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isConnected;

  const CyberButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isConnected = false,
  });

  @override
  State<CyberButton> createState() => _CyberButtonState();
}

class _CyberButtonState extends State<CyberButton> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotationController;
  late Animation<double> _scaleAnim;
  late Animation<double> _glowAnim;

  @override
  void initState() {
    super.initState();
    
    // Pulse Animation
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    
    _scaleAnim = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    _glowAnim = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    // Rotation Animation for ring
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isConnected ? AppTheme.accentCyan : AppTheme.primaryYellow;
    
    return GestureDetector(
      onTap: widget.onPressed,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          return Transform.scale(
            scale: widget.isConnected ? _scaleAnim.value : 1.0,
            child: SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer Rotating Ring
                  Transform.rotate(
                    angle: _rotationController.value * 2 * math.pi,
                    child: Container(
                      width: 210,
                      height: 210,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          colors: [
                            color.withValues(alpha: 0.0),
                            color.withValues(alpha: 0.5),
                            color.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  // Glow Effect
                  Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: _glowAnim.value * 0.5),
                          blurRadius: widget.isConnected ? 50 : 25,
                          spreadRadius: widget.isConnected ? 15 : 5,
                        ),
                      ],
                    ),
                  ),
                  
                  // Glassmorphism Container
                  ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.6),
                          border: Border.all(
                            color: color.withValues(alpha: 0.6),
                            width: 2.5,
                          ),
                          gradient: RadialGradient(
                            colors: [
                              color.withValues(alpha: 0.15),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.7],
                          ),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: color.withValues(alpha: 0.1),
                                ),
                                child: Icon(
                                  widget.isConnected ? Icons.power_settings_new : Icons.power_settings_new,
                                  color: color,
                                  size: 50,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                widget.label,
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 3,
                                  color: color,
                                  shadows: [
                                    Shadow(
                                      blurRadius: 20,
                                      color: color,
                                    ),
                                    Shadow(
                                      blurRadius: 40,
                                      color: color.withValues(alpha: 0.5),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
