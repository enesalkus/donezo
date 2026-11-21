import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// Minimalist, distraction-free breathing exercise screen reached from the SOS button.
/// Guides the user through a continuous 4-4-4 breathing cycle (Inhale -> Hold -> Exhale)
/// using a softly layered MindSafe Teal animation.
class CalmingCenterScreen extends StatefulWidget {
  const CalmingCenterScreen({super.key});

  @override
  State<CalmingCenterScreen> createState() => _CalmingCenterScreenState();
}

class _CalmingCenterScreenState extends State<CalmingCenterScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _cycleDuration = Duration(seconds: 12);

  late final AnimationController _controller;
  bool _isStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _cycleDuration,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startBreathing() {
    if (_isStarted) return;
    setState(() {
      _isStarted = true;
    });
    _controller.repeat();
  }

  /// Computes the normalized circle expansion in [0.0, 1.0] for the 4-4-4 cycle:
  /// - [0.0, 1/3): 4s Inhale (smoothly expands 0.0 -> 1.0)
  /// - [1/3, 2/3): 4s Hold (remains steadily at 1.0)
  /// - [2/3, 1.0): 4s Exhale (smoothly shrinks 1.0 -> 0.0)
  double _breathScaleFor(double t) {
    const double oneThird = 1.0 / 3.0;
    const double twoThirds = 2.0 / 3.0;

    if (t < oneThird) {
      final phaseProgress = (t / oneThird).clamp(0.0, 1.0);
      return Curves.easeInOutSine.transform(phaseProgress);
    }
    if (t < twoThirds) {
      return 1.0;
    }
    final phaseProgress = ((t - twoThirds) / oneThird).clamp(0.0, 1.0);
    return 1.0 - Curves.easeInOutSine.transform(phaseProgress);
  }

  /// Returns the calming cue label for the active 4-second phase.
  String _phaseLabelFor(double t) {
    if (t < 1.0 / 3.0) {
      return 'Breathe In';
    }
    if (t < 2.0 / 3.0) {
      return 'Hold';
    }
    return 'Breathe Out';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final guidanceColor = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.lightTextSecondary;

    final coreGradientColors = isDark
        ? const [
            AppConstants.primaryTealLight,
            AppConstants.primaryTealDark,
          ]
        : const [
            AppConstants.primaryTealLight,
            AppConstants.primaryTeal,
          ];

    final coreBorderColor = isDark
        ? AppConstants.accentMint.withValues(alpha: 0.65)
        : AppConstants.pastelTeal.withValues(alpha: 0.7);

    final glowColor =
        isDark ? AppConstants.accentMint : AppConstants.primaryTeal;

    final outerAuraColor = isDark
        ? AppConstants.accentMint.withValues(alpha: 0.10)
        : AppConstants.softSage.withValues(alpha: 0.24);

    final middleAuraColor = isDark
        ? AppConstants.accentMint.withValues(alpha: 0.18)
        : AppConstants.accentMint.withValues(alpha: 0.22);

    final circleTextColor =
        isDark ? AppConstants.darkTextPrimary : Colors.white;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calming Center'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
          child: Column(
            children: [
              // Subtle, calming instruction
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Follow the circle. Focus solely on your breath to let the wave of anxiety pass.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13.5,
                    height: 1.5,
                    color: guidanceColor,
                    letterSpacing: 0.1,
                  ),
                ),
              ),

              // Centered continuous 4-4-4 breathing animation
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final available = math.min(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    final maxCoreDiameter =
                        (available * 0.76).clamp(160.0, 280.0);
                    final minCoreDiameter = (maxCoreDiameter * 0.60).clamp(
                      math.min(156.0, maxCoreDiameter * 0.72),
                      172.0,
                    );
                    final auraAllowance =
                        (available - maxCoreDiameter).clamp(24.0, 68.0);

                    return Center(
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final t = _controller.value;
                          final breathScale =
                              _isStarted ? _breathScaleFor(t) : 0.0;
                          final phaseLabel = _isStarted
                              ? _phaseLabelFor(t)
                              : 'Tap to Start';

                          final coreDiameter = minCoreDiameter +
                              (maxCoreDiameter - minCoreDiameter) * breathScale;
                          final middleDiameter = coreDiameter +
                              auraAllowance * (0.28 + 0.22 * breathScale);
                          final outerDiameter = coreDiameter +
                              auraAllowance * (0.52 + 0.48 * breathScale);

                          return SizedBox(
                            width: maxCoreDiameter + auraAllowance,
                            height: maxCoreDiameter + auraAllowance,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Outer soft halo layer
                                Container(
                                  width: outerDiameter,
                                  height: outerDiameter,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: outerAuraColor,
                                  ),
                                ),

                                // Middle soft layer
                                Container(
                                  width: middleDiameter,
                                  height: middleDiameter,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: middleAuraColor,
                                  ),
                                ),

                                // Core breathing circle with soft glow and tap-to-start
                                Semantics(
                                  button: !_isStarted,
                                  label: _isStarted
                                      ? phaseLabel
                                      : 'Tap to Start breathing exercise',
                                  child: Container(
                                    width: coreDiameter,
                                    height: coreDiameter,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        center: const Alignment(-0.25, -0.25),
                                        radius: 0.95,
                                        colors: coreGradientColors,
                                      ),
                                      border: Border.all(
                                        color: coreBorderColor,
                                        width: 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: glowColor.withValues(
                                            alpha: isDark
                                                ? 0.20 + 0.14 * breathScale
                                                : 0.18 + 0.14 * breathScale,
                                          ),
                                          blurRadius: 20 + 16 * breathScale,
                                          spreadRadius: 2 + 4 * breathScale,
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      type: MaterialType.transparency,
                                      shape: const CircleBorder(),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: _isStarted
                                            ? null
                                            : _startBreathing,
                                        splashColor: circleTextColor.withValues(
                                          alpha: 0.16,
                                        ),
                                        highlightColor:
                                            circleTextColor.withValues(
                                          alpha: 0.08,
                                        ),
                                        child: Center(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 18,
                                            ),
                                            child: AnimatedSwitcher(
                                              duration: const Duration(
                                                milliseconds: 350,
                                              ),
                                              child: FittedBox(
                                                key: ValueKey<String>(
                                                  phaseLabel,
                                                ),
                                                fit: BoxFit.scaleDown,
                                                child: Text(
                                                  phaseLabel,
                                                  maxLines: 1,
                                                  softWrap: false,
                                                  textAlign: TextAlign.center,
                                                  style: theme
                                                      .textTheme.titleMedium
                                                      ?.copyWith(
                                                    fontSize: 19,
                                                    fontWeight: FontWeight.w600,
                                                    letterSpacing: 0.4,
                                                    color: circleTextColor,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
