import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/icon_badge.dart';

class UsageTourOverlay extends StatefulWidget {
  final VoidCallback onFinish;

  const UsageTourOverlay({super.key, required this.onFinish});

  @override
  State<UsageTourOverlay> createState() => _UsageTourOverlayState();
}

class _UsageTourOverlayState extends State<UsageTourOverlay> {
  static const _steps = [
    _TourStep(
      title: 'Inicio',
      description:
          'Tu día en un vistazo. Toca Empezar para hacer 25 minutos de foco.',
      icon: Icons.home_outlined,
      color: AppTheme.primary,
    ),
    _TourStep(
      title: 'Tareas',
      description:
          'Toca el círculo para completar. Desliza a la izquierda para eliminar. Conecta Canvas desde Perfil para traer tus entregas.',
      icon: Icons.check_circle_outline_rounded,
      color: AppTheme.primary,
    ),
    _TourStep(
      title: 'Balance',
      description:
          'Toca las gotas para registrar agua. Si te equivocas, toca Deshacer.',
      icon: Icons.water_drop_outlined,
      color: AppTheme.water,
    ),
    _TourStep(
      title: 'Perfil',
      description: 'Tu planta crece con tu nivel. Gana XP y cuida tu racha.',
      icon: Icons.person_outline_rounded,
      color: AppTheme.accentSand,
    ),
  ];

  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage == _steps.length - 1) {
      widget.onFinish();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _steps.length - 1;
    return Material(
      color: AppTheme.bgSand,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: widget.onFinish,
                  child: Text(
                    'Omitir',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppTheme.primary,
                        ),
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _steps.length,
                  onPageChanged: (page) => setState(() => _currentPage = page),
                  itemBuilder: (context, index) {
                    final step = _steps[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconBadge(
                          icon: step.icon,
                          color: step.color,
                          size: 76,
                          iconSize: 36,
                        ),
                        const SizedBox(height: 28),
                        Text(
                          step.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontFamily: AppTheme.fontSerif,
                                color: AppTheme.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 12),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Text(
                            step.description,
                            textAlign: TextAlign.center,
                            style:
                                Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      color: AppTheme.textSecondary,
                                      height: 1.5,
                                    ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _steps.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: index == _currentPage ? 22 : 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: index == _currentPage
                          ? AppTheme.primary
                          : AppTheme.borderSubtle,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AppButton(
                text: isLastPage ? 'Comenzar' : 'Siguiente',
                onTap: _next,
                width: double.infinity,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TourStep {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const _TourStep({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}
