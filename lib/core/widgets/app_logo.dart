import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final bool showWordmark;
  final bool showTagline;

  const AppLogo({
    super.key,
    this.size = 64.0,
    this.showWordmark = true,
    this.showTagline = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/logo_symbol_colored.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
        ),
        if (showWordmark) ...[
          SizedBox(height: size * 0.14),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: TextStyle(
                fontFamily: AppTheme.fontSerif,
                fontSize: (size * 0.36).clamp(18.0, 32.0),
                fontWeight: FontWeight.w600,
                letterSpacing: -0.5,
              ),
              children: const [
                TextSpan(
                  text: 'Equilibra-',
                  style: TextStyle(color: AppTheme.primary),
                ),
                TextSpan(
                  text: 'U',
                  style: TextStyle(color: AppTheme.accentRose),
                ),
              ],
            ),
          ),
        ],
        if (showWordmark && showTagline) ...[
          const SizedBox(height: 4),
          const Text(
            'Tu equilibrio, entre clase y clase.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.fontSans,
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w400,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ],
    );
  }
}
