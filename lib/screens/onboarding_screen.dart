import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../services/preferences_service.dart';
import 'home_screen.dart';

/// Three-slide calming onboarding flow shown on first launch to introduce
/// Donezo's photo verification, Healing Mode, and SOS Calming Center.
class OnboardingScreen extends StatefulWidget {
  final PreferencesService? preferencesService;

  const OnboardingScreen({
    super.key,
    this.preferencesService,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isCompleting = false;

  PreferencesService get _preferencesService =>
      widget.preferencesService ?? PreferencesService.instance;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      icon: Icons.verified_outlined,
      title: 'Check Once, Feel Sure',
      description:
          'Complete your daily routines and capture private photo evidence so you never have to walk back and double-check.',
      useCalmAlertAccent: false,
    ),
    _OnboardingSlide(
      icon: Icons.spa_outlined,
      title: 'Trust Your Memory Again',
      description:
          'Turn on Healing Mode to set a daily photo quota that gently steps down each week—helping you rebuild confidence at your own pace.',
      useCalmAlertAccent: false,
    ),
    _OnboardingSlide(
      icon: Icons.favorite_outline_rounded,
      title: 'Instant Calm, Anytime',
      description:
          'Whenever anxiety spikes, tap the SOS button for guided breathing exercises designed to ground you in seconds.',
      useCalmAlertAccent: true,
    ),
  ];

  bool get _isLastSlide => _currentPage == _slides.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    if (_isCompleting) return;
    _isCompleting = true;

    await _preferencesService.setHasCompletedOnboarding(true);
    if (!mounted) return;

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const HomeScreen(),
      ),
    );
  }

  void _handleNextPressed() {
    if (_isLastSlide) {
      _completeOnboarding();
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final primaryAccent =
        isDark ? AppConstants.accentMint : AppConstants.primaryTeal;
    final primaryTextColor =
        isDark ? AppConstants.darkTextPrimary : AppConstants.lightTextPrimary;
    final secondaryTextColor = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.lightTextSecondary;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with subtle brand mark and Skip button (hidden on last slide)
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppConstants.accentMint.withValues(alpha: 0.18)
                                : AppConstants.pastelTeal,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.shield_outlined,
                            size: 18,
                            color: primaryAccent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AppConstants.appName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: primaryAccent,
                          ),
                        ),
                      ],
                    ),
                    if (!_isLastSlide)
                      TextButton(
                        onPressed: _completeOnboarding,
                        style: TextButton.styleFrom(
                          foregroundColor: secondaryTextColor,
                        ),
                        child: const Text(
                          'Skip',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Onboarding Slides
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return _OnboardingSlideView(
                    slide: slide,
                    isDark: isDark,
                    primaryAccent: primaryAccent,
                    primaryTextColor: primaryTextColor,
                    secondaryTextColor: secondaryTextColor,
                  );
                },
              ),
            ),

            // Bottom Page Indicator Dots + Primary Action Button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (index) {
                      final isActive = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isActive ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? primaryAccent
                              : (isDark
                                  ? AppConstants.darkBorder
                                  : AppConstants.lightBorder),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: _handleNextPressed,
                        style: FilledButton.styleFrom(
                          backgroundColor: primaryAccent,
                          foregroundColor: isDark
                              ? AppConstants.darkBackground
                              : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: Text(_isLastSlide ? 'Get Started' : 'Next'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlide {
  final IconData icon;
  final String title;
  final String description;
  final bool useCalmAlertAccent;

  const _OnboardingSlide({
    required this.icon,
    required this.title,
    required this.description,
    required this.useCalmAlertAccent,
  });
}

class _OnboardingSlideView extends StatelessWidget {
  final _OnboardingSlide slide;
  final bool isDark;
  final Color primaryAccent;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const _OnboardingSlideView({
    required this.slide,
    required this.isDark,
    required this.primaryAccent,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentColor = slide.useCalmAlertAccent
        ? (isDark
            ? AppConstants.sosDarkBackground
            : AppConstants.sosLightBackground)
        : primaryAccent;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Calming layered circular icon illustration
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withValues(alpha: isDark ? 0.12 : 0.10),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accentColor.withValues(alpha: isDark ? 0.20 : 0.16),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      slide.icon,
                      size: 44,
                      color: accentColor,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: primaryTextColor,
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Text(
                    slide.description,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 15.5,
                      height: 1.55,
                      color: secondaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
