import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/shine.dart';

class CanvasConnectDialog extends StatefulWidget {
  final AppState appState;

  const CanvasConnectDialog({Key? key, required this.appState}) : super(key: key);

  @override
  State<CanvasConnectDialog> createState() => _CanvasConnectDialogState();
}

class _CanvasConnectDialogState extends State<CanvasConnectDialog> {
  final _domainController = TextEditingController(text: 'miuniversidad.instructure.com');
  final _tokenController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _domainController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  void _submit() async {
    setState(() => _isLoading = true);
    await widget.appState.connectAndSyncCanvas(
      _domainController.text.trim(),
      _tokenController.text.trim().isEmpty ? 'demo_token_xyz' : _tokenController.text.trim(),
    );
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.healthGreen,
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '¡Conectado con Canvas! Se sincronizaron tus tareas y cursos (+150 XP)',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppTheme.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.canvasBrand.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.school_outlined, color: AppTheme.canvasBrand, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Conectar Canvas LMS',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textMain),
                      ),
                      Text(
                        'Sincroniza tus cursos y entregas',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSub),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Dominio Canvas de tu Universidad:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _domainController,
              decoration: InputDecoration(
                hintText: 'canvas.tuuniversidad.edu',
                prefixIcon: const Icon(Icons.link, size: 20),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Token de Acceso Personal:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            const Text(
              'En Canvas: Cuenta > Ajustes > + Nuevo token de acceso',
              style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _tokenController,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'Pega tu token aquí (o deja en blanco para demo)',
                prefixIcon: Icon(Icons.key, size: 20),
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            if (_isLoading) ...[
              const SizedBox(height: 16),
              const ShimmerSkeleton(width: double.infinity, height: 16),
              const SizedBox(height: 8),
              const ShimmerSkeleton(width: 200, height: 14),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: AppButton.text(
                    text: 'Cancelar',
                    height: 48,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: AppButton(
                    text: 'Sincronizar Ahora',
                    height: 48,
                    isLoading: _isLoading,
                    onTap: _isLoading ? null : _submit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
