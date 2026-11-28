import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_button.dart';
import '../services/canvas_service.dart';

class CanvasConnectDialog extends StatefulWidget {
  final AppState appState;

  const CanvasConnectDialog({super.key, required this.appState});

  @override
  State<CanvasConnectDialog> createState() => _CanvasConnectDialogState();
}

class _CanvasConnectDialogState extends State<CanvasConnectDialog> {
  final _domainController = TextEditingController(text: 'canvas.instructure.com');
  final _tokenController = TextEditingController();
  bool _obscureToken = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _domainController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _connectReal() async {
    final domain = _domainController.text.trim();
    final token = _tokenController.text.trim();

    if (domain.isEmpty) {
      setState(() => _errorMessage = 'Ingresa el dominio o URL de tu universidad.');
      return;
    }

    if (token.isEmpty) {
      setState(() => _errorMessage = 'Ingresa tu token personal de Canvas.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await widget.appState.connectAndSyncCanvas(domain, token, demo: false);
      if (mounted) {
        final userName = widget.appState.canvasService.connectedUserName ?? 'Estudiante';
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.primary,
            content: Text(
              'Conectado como $userName. Cursos y entregas sincronizados.',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        );
      }
    } on CanvasException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'No se pudo conectar con Canvas. Verifica los datos.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _connectDemo() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await widget.appState.connectAndSyncCanvas('canvas.demo.instructure.com', '', demo: true);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTheme.primary,
            content: Text(
              'Conectado en modo demo con datos de prueba.',
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error al activar modo demo.';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.tint(AppTheme.canvasBrand),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: AppTheme.canvasBrand,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Conectar Canvas LMS',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          'Sincroniza tus cursos y entregas',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // URL / Dominio
              Text(
                'INSTITUCIÓN O DOMINIO',
                style: AppTheme.sectionTitleStyle,
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _domainController,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  hintText: 'canvas.instructure.com o URL universitaria',
                  prefixIcon: const Icon(Icons.link_rounded, size: 20, color: AppTheme.textSecondary),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  filled: true,
                  fillColor: AppTheme.bgSand,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Token
              Text(
                'TOKEN DE ACCESO PERSONAL',
                style: AppTheme.sectionTitleStyle,
              ),
              const SizedBox(height: 4),
              Text(
                'En Canvas: Perfil > Configuraciones > Nuevo token de acceso',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _tokenController,
                obscureText: _obscureToken,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  hintText: 'Pega tu token de acceso aquí',
                  prefixIcon: const Icon(Icons.key_rounded, size: 20, color: AppTheme.textSecondary),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureToken ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                      color: AppTheme.textSecondary,
                    ),
                    onPressed: () => setState(() => _obscureToken = !_obscureToken),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  filled: true,
                  fillColor: AppTheme.bgSand,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.tint(AppTheme.accentRose),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 18, color: AppTheme.accentRose),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.accentRose,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Botones de acción
              AppButton(
                text: 'Conectar',
                height: 46,
                isLoading: _isLoading,
                onTap: _isLoading ? null : _connectReal,
              ),
              const SizedBox(height: 8),
              AppButton.text(
                text: 'Probar con datos demo',
                height: 40,
                onTap: _isLoading ? null : _connectDemo,
              ),
              const SizedBox(height: 4),
              Center(
                child: AppButton.text(
                  text: 'Cancelar',
                  height: 36,
                  onTap: _isLoading ? null : () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
