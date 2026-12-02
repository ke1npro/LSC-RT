import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/config/offline_video_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/repositories/i_vision_repository.dart';
import '../../viewmodels/avatar_viewmodel.dart';
import '../../viewmodels/dictionary_viewmodel.dart';
import '../../viewmodels/settings_viewmodel.dart';
import '../../viewmodels/teaching_viewmodel.dart';
import '../../widgets/glass_top_bar.dart';
import '../tutorial/interactive_tutorial_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settingsVm = context.watch<SettingsViewModel>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 80, 20, 40),
              children: [
                // SECCIÓN 0: APARIENCIA Y TEMA VISUAL
                _buildSectionHeader('APARIENCIA Y TEMA'),
                const SizedBox(height: 10),
                _buildCard([
                  _buildThemeSelectorTile(settingsVm),
                ]),

                const SizedBox(height: 24),

                // SECCIÓN 1: DICCIONARIO Y SEÑAS PRECARGADAS
                _buildSectionHeader('DICCIONARIO Y SEÑAS PRECARGADAS'),
                const SizedBox(height: 10),
                _buildCard([
                  _buildSwitchTile(
                    icon: Icons.library_books_outlined,
                    iconColor: AppColors.guideViolet,
                    title: 'Señas precargadas del banco base',
                    subtitle: settingsVm.preloadedSignsCount > 0
                        ? 'Incluye ${settingsVm.preloadedSignsCount} señas iniciales identificadas con la insignia P.'
                        : 'Activa o desactiva las señas iniciales del sistema (insignia P).',
                    value: settingsVm.showPreloadedSigns,
                    onChanged: (val) async {
                      await settingsVm.setShowPreloadedSigns(val);
                      if (!context.mounted) return;
                      await _refreshSignConsumers(context);
                    },
                  ),
                ]),

                const SizedBox(height: 24),

                // SECCIÓN 1: SUPERPOSICIONES Y VISIÓN
                _buildSectionHeader('SUPERPOSICIONES Y VISIÓN'),
                const SizedBox(height: 10),
                _buildCard([
                  _buildSwitchTile(
                    icon: Icons.hub_outlined,
                    iconColor: AppColors.cyanAccent,
                    title: 'Overlay MediaPipe en Traducción',
                    subtitle:
                        'Dibuja el esqueleto anatómico y articulaciones en tiempo real.',
                    value: settingsVm.showMediaPipeOverlay,
                    onChanged: (val) =>
                        settingsVm.setShowMediaPipeOverlay(val),
                  ),
                  Divider(height: 1, color: AppColors.glassBorder),
                  _buildSwitchTile(
                    icon: Icons.crop_free_rounded,
                    iconColor: AppColors.cyanAccent,
                    title: 'Detección y Visor Facial',
                    subtitle:
                        'Muestra el visor tecnológico de 4 esquinas sobre el rostro.',
                    value: settingsVm.showFaceDetection,
                    onChanged: (val) => settingsVm.setShowFaceDetection(val),
                  ),
                  Divider(height: 1, color: AppColors.glassBorder),
                  _buildSwitchTile(
                    icon: Icons.school_outlined,
                    iconColor: AppColors.guideViolet,
                    title: 'Overlay MediaPipe en Enseñanza',
                    subtitle:
                        'Superpone tu esqueleto real sobre el modelo guía del tutor.',
                    value: settingsVm.showTeachingMediaPipeOverlay,
                    onChanged: (val) =>
                        settingsVm.setShowTeachingMediaPipeOverlay(val),
                  ),
                  Divider(height: 1, color: AppColors.glassBorder),
                  _buildRotationTile(
                    context: context,
                    icon: Icons.screen_rotation_outlined,
                    iconColor: AppColors.cyanAccent,
                    title: 'Orientación del Modelo (MediaPipe)',
                    subtitle:
                        'Compensa el ángulo del sensor para alinear el esqueleto con la pantalla.',
                    currentValue: settingsVm.modelRotationDegrees,
                    onChanged: (val) {
                      settingsVm.setModelRotationDegrees(val);
                      context.read<IVisionRepository>().setRotation(val);
                    },
                  ),
                ]),

                const SizedBox(height: 28),

                // SECCIÓN 2: RENDIMIENTO Y MOTOR DE VISIÓN
                _buildSectionHeader('RENDIMIENTO Y MOTOR DE VISIÓN'),
                const SizedBox(height: 10),
                _buildCard([
                  _buildSwitchTile(
                    icon: Icons.speed_rounded,
                    iconColor: AppColors.mintGreen,
                    title: 'Modo Alto Rendimiento (Baja Resolución)',
                    subtitle:
                        'Reduce la resolución de la cámara para que MediaPipe procese a 25-30 FPS fluidos.',
                    value: settingsVm.highPerformanceCamera,
                    onChanged: (val) =>
                        settingsVm.setHighPerformanceCamera(val),
                  ),
                  Divider(height: 1, color: AppColors.glassBorder),
                  _buildSwitchTile(
                    icon: Icons.memory_rounded,
                    iconColor: AppColors.cyanAccent,
                    title: 'Acelerador GPU para MediaPipe',
                    subtitle:
                        'Alterna entre aceleración GPU y CPU XNNPACK (recomendado desactivado en gama media/baja).',
                    value: settingsVm.useGpuDelegate,
                    onChanged: (val) => settingsVm.setUseGpuDelegate(val),
                  ),
                  Divider(height: 1, color: AppColors.glassBorder),
                  _buildOfflineFpsTile(
                    icon: Icons.shutter_speed_rounded,
                    iconColor: AppColors.mintGreen,
                    title: 'FPS de Procesamiento Offline',
                    subtitle:
                        'Menor FPS acelera el análisis de videos largos (Paso a Paso y Diccionario).',
                    currentValue: settingsVm.offlineVideoFps,
                    onChanged: (val) => settingsVm.setOfflineVideoFps(val),
                  ),
                  Divider(height: 1, color: AppColors.glassBorder),
                  _buildOfflineQualityTile(
                    icon: Icons.tune_rounded,
                    iconColor: AppColors.cyanAccent,
                    title: 'Calidad de Procesamiento Offline',
                    subtitle:
                        'Controla la resolución de entrada a MediaPipe para equilibrar velocidad y precisión.',
                    currentValue: settingsVm.offlineQualityPreset,
                    onChanged: (val) => settingsVm.setOfflineQualityPreset(val),
                  ),
                  Divider(height: 1, color: AppColors.glassBorder),
                  _buildOfflineThreadsTile(
                    icon: Icons.memory_rounded,
                    iconColor: AppColors.mintGreen,
                    currentValue: settingsVm.offlineProcessingThreads,
                    maxThreads: settingsVm.maxProcessingThreads,
                    onChanged: (val) => settingsVm.setOfflineProcessingThreads(val),
                  ),
                ]),

                const SizedBox(height: 28),

                // SECCIÓN 3: GESTIÓN DE DATASET Y RESTAURACIÓN DE FÁBRICA
                _buildSectionHeader('GESTIÓN DE DATASET Y OVERRIDES'),
                const SizedBox(height: 10),
                _buildCard([
                  ListTile(
                    leading: Icon(Icons.inventory_2_outlined,
                        color: AppColors.cyanAccent, size: 22),
                    title: Text(
                      'Dataset Original de Fábrica',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${settingsVm.factorySignsCount} señas canónicas base cargadas de assets.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.mintGreen.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Activo',
                        style: TextStyle(
                          color: AppColors.mintGreen,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Divider(height: 1, color: AppColors.glassBorder),
                  ListTile(
                    leading: Icon(
                      Icons.tune_outlined,
                      color: settingsVm.hasCustomOverrides
                          ? AppColors.amberWarning
                          : AppColors.textMuted,
                      size: 22,
                    ),
                    title: Text(
                      'Overrides Personalizados de Usuario',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      settingsVm.hasCustomOverrides
                          ? '${settingsVm.customOverridesCount} señas personalizadas en almacenamiento local.'
                          : 'Sin modificaciones locales (usando valores de fábrica).',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Divider(height: 1, color: AppColors.glassBorder),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.restore_rounded, size: 20),
                        label: const Text(
                          'Restablecer a valores de fábrica',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.redError,
                          side: BorderSide(color: AppColors.redError),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: AppColors.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(color: AppColors.glassBorder),
                              ),
                              title: Text(
                                '¿Restablecer Dataset?',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              content: Text(
                                'Se eliminarán todos los overrides y calibraciones locales, restaurando la base de datos de señas canónica de fábrica.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(false),
                                  child: Text('Cancelar',
                                      style: TextStyle(
                                          color: AppColors.textSecondary)),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.of(ctx).pop(true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.redError,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Restablecer'),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            final success =
                                await settingsVm.restoreFactoryDataset();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    success
                                        ? 'Base de datos restaurada a valores canónicos de fábrica.'
                                        : 'Autenticación biométrica requerida no completada.',
                                  ),
                                  duration: const Duration(seconds: 3),
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ),
                ]),

                const SizedBox(height: 24),

                // SECCIÓN 5: AYUDA Y TUTORIAL
                _buildSectionHeader('AYUDA Y TUTORIAL'),
                const SizedBox(height: 10),
                _buildCard([
                  ListTile(
                    leading: Icon(Icons.menu_book_rounded,
                        color: AppColors.cyanAccent, size: 22),
                    title: Text(
                      'Ver tutorial interactivo',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Recorre paso a paso cómo grabar, traducir y practicar tus señas.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    trailing: Icon(Icons.chevron_right_rounded,
                        color: AppColors.textSecondary),
                    onTap: () => InteractiveTutorialScreen.show(context),
                  ),
                ]),

                const SizedBox(height: 28),

                // SECCIÓN 7: INFORMACIÓN DEL SISTEMA
                _buildSectionHeader('INFORMACIÓN DEL SISTEMA'),
                const SizedBox(height: 10),
                _buildCard([
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LSC RT — Reconocimiento en Tiempo Real',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Versión 2.1.0 (Clean Architecture + Avatar Cinemático)\nMotor de Visión: MediaPipe Hand Landmarker + MLKit Face\nSíntesis: Hermite Cubic Blending\nClasificación: Distancia Euclidiana y DTW en Espacio Normalizado',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
              ],
            ),
          ),

          // Barra Superior Flotante
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: GlassTopBar(
              title: 'Configuración',
              subtitle: 'Preferencias de Visión y Sistema',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshSignConsumers(BuildContext context) async {
    try {
      context.read<DictionaryViewModel>().refresh();
    } catch (_) {}
    if (!context.mounted) return;
    try {
      await context.read<AvatarViewModel>().refresh();
    } catch (_) {}
    if (!context.mounted) return;
    try {
      await context.read<TeachingViewModel>().refreshCatalog();
    } catch (_) {}
  }

  Widget _buildThemeSelectorTile(SettingsViewModel settingsVm) {
    final currentId = settingsVm.appThemeId;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.palette_outlined,
                  color: AppColors.cyanAccent, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tema de la Aplicación',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Alterna entre la interfaz oscura neón y el tema claro blanco con verde.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildThemeOptionCard(
                  label: AppColors.labelForTheme(AppColors.themeDarkNeon),
                  isSelected: currentId == AppColors.themeDarkNeon,
                  previewBg: const Color(0xFF0B1020),
                  previewAccent: const Color(0xFF3DD9EB),
                  previewText: const Color(0xFFF4F6FB),
                  onTap: () =>
                      settingsVm.setAppThemeId(AppColors.themeDarkNeon),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildThemeOptionCard(
                  label: AppColors.labelForTheme(AppColors.themeWhiteGreen),
                  isSelected: currentId == AppColors.themeWhiteGreen,
                  previewBg: const Color(0xFFFFFFFF),
                  previewAccent: const Color(0xFF0E8F55),
                  previewText: const Color(0xFF0F291E),
                  onTap: () =>
                      settingsVm.setAppThemeId(AppColors.themeWhiteGreen),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOptionCard({
    required String label,
    required bool isSelected,
    required Color previewBg,
    required Color previewAccent,
    required Color previewText,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.cyanAccent.withValues(alpha: 0.12)
              : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.cyanAccent : AppColors.glassBorder,
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: previewBg,
                shape: BoxShape.circle,
                border: Border.all(
                  color: previewAccent,
                  width: 2.2,
                ),
              ),
              child: Center(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: previewAccent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? AppColors.cyanAccent
                      : AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.cyanAccent,
                size: 16,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: TextStyle(
          color: AppColors.cyanAccent,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.glassBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile.adaptive(
      secondary: Icon(icon, color: iconColor, size: 22),
      title: Text(
        title,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          subtitle,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            height: 1.3,
          ),
        ),
      ),
      value: value,
      activeTrackColor: iconColor,
      activeThumbColor: Colors.white,
      onChanged: onChanged,
    );
  }

  Widget _buildRotationTile({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required int currentValue,
    required ValueChanged<int> onChanged,
  }) {
    final safeValue =
        const [0, 90, 180, 270].contains(currentValue) ? currentValue : 270;
    return _buildDropdownTile<int>(
      icon: icon,
      iconColor: iconColor,
      title: title,
      subtitle: subtitle,
      value: safeValue,
      valueColor: AppColors.cyanAccent,
      items: const [
        DropdownMenuItem(value: 0, child: Text('0°')),
        DropdownMenuItem(value: 90, child: Text('90°')),
        DropdownMenuItem(value: 180, child: Text('180°')),
        DropdownMenuItem(value: 270, child: Text('270°')),
      ],
      onChanged: onChanged,
    );
  }

  Widget _buildOfflineFpsTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required int currentValue,
    required ValueChanged<int> onChanged,
  }) {
    return _buildDropdownTile<int>(
      icon: icon,
      iconColor: iconColor,
      title: title,
      subtitle: subtitle,
      value: OfflineVideoConfig.sanitizeFps(currentValue),
      valueColor: AppColors.mintGreen,
      items: OfflineVideoConfig.validFps
          .map((fps) => DropdownMenuItem(value: fps, child: Text('$fps FPS')))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildOfflineQualityTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String currentValue,
    required ValueChanged<String> onChanged,
  }) {
    return _buildDropdownTile<String>(
      icon: icon,
      iconColor: iconColor,
      title: title,
      subtitle: subtitle,
      value: OfflineVideoConfig.sanitizePreset(currentValue),
      valueColor: AppColors.cyanAccent,
      items: OfflineVideoConfig.validPresets
          .map(
            (preset) => DropdownMenuItem(
              value: preset,
              child: Text(OfflineVideoConfig.labelForPreset(preset)),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildOfflineThreadsTile({
    required IconData icon,
    required Color iconColor,
    required int currentValue,
    required int maxThreads,
    required ValueChanged<int> onChanged,
  }) {
    final safeMax = maxThreads.clamp(1, 16);
    final safeVal = currentValue.clamp(1, safeMax);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hilos CPU en Procesamiento Offline',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Workers paralelos en CPU (sin GPU activa) para acelerar el análisis usando más RAM.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.mintGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.mintGreen.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  '$safeVal / $safeMax hilos',
                  style: TextStyle(
                    color: AppColors.mintGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          Slider(
            value: safeVal.toDouble(),
            min: 1,
            max: safeMax.toDouble(),
            divisions: safeMax > 1 ? safeMax - 1 : null,
            activeColor: AppColors.mintGreen,
            inactiveColor: AppColors.glassBorder,
            label: '$safeVal',
            onChanged: safeMax > 1 ? (v) => onChanged(v.round()) : null,
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownTile<T>({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required T value,
    required Color valueColor,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T> onChanged,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor, size: 22),
      title: Text(
        title,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
          height: 1.3,
        ),
      ),
      trailing: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          dropdownColor: AppColors.surface,
          style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          items: items,
          onChanged: (val) {
            if (val != null) onChanged(val);
          },
        ),
      ),
    );
  }
}
