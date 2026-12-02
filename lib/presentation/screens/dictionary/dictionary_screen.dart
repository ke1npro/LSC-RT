import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/recorded_sign.dart';
import '../../viewmodels/avatar_viewmodel.dart';
import '../../viewmodels/dictionary_viewmodel.dart';
import '../../viewmodels/teaching_viewmodel.dart';
import '../../widgets/glass_top_bar.dart';
import '../../widgets/preloaded_sign_badge.dart';
import 'recorded_sign_playback_dialog.dart';
import 'sign_recorder_wizard_screen.dart';

class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key});

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DictionaryViewModel>().initialize();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openRecorder() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const SignRecorderWizardScreen()),
    );
    if (!mounted || result != true) return;
    context.read<DictionaryViewModel>().initialize();
  }

  Future<void> _syncOtherTabs() async {
    try {
      await context.read<AvatarViewModel>().refresh();
    } catch (_) {}
    if (!mounted) return;
    try {
      await context.read<TeachingViewModel>().refreshCatalog();
    } catch (_) {}
  }

  Future<void> _exportDictionary(DictionaryViewModel vm) async {
    final all = vm.allSignsIncludingDisabled;
    if (all.isEmpty) return;

    final selectedIds = all.where((s) => !s.isPreloaded).map((s) => s.id).toSet();
    if (selectedIds.isEmpty) {
      selectedIds.addAll(all.map((s) => s.id));
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            'Seleccionar señas a exportar',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    TextButton(
                      onPressed: () => setDialogState(
                        () => selectedIds.addAll(all.map((s) => s.id)),
                      ),
                      child: const Text('Todas'),
                    ),
                    TextButton(
                      onPressed: () => setDialogState(() {
                        selectedIds
                          ..clear()
                          ..addAll(all.where((s) => !s.isPreloaded).map((s) => s.id));
                      }),
                      child: const Text('Solo mías'),
                    ),
                    TextButton(
                      onPressed: () => setDialogState(selectedIds.clear),
                      child: const Text('Ninguna'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: all.length,
                    itemBuilder: (_, idx) {
                      final s = all[idx];
                      final checked = selectedIds.contains(s.id);
                      return CheckboxListTile(
                        dense: true,
                        activeColor: AppColors.cyanAccent,
                        value: checked,
                        onChanged: (val) => setDialogState(() {
                          if (val == true) {
                            selectedIds.add(s.id);
                          } else {
                            selectedIds.remove(s.id);
                          }
                        }),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                s.word,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (s.isPreloaded) ...[
                              const SizedBox(width: 6),
                              const PreloadedSignBadge(compact: true),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${s.category} · ${s.isBimanual ? "2 Manos" : "1 Mano"}',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Cancelar',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.cyanAccent,
                foregroundColor: AppColors.onAccent,
              ),
              onPressed: selectedIds.isEmpty
                  ? null
                  : () => Navigator.of(ctx).pop(true),
              child: Text('Exportar (${selectedIds.length})'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    final jsonStr = await vm.exportDictionary(signIds: selectedIds);
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('JSON Exportado',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Exportación con ${selectedIds.length} señas en formato JSON:',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              height: 140,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: SingleChildScrollView(
                child: Text(
                  jsonStr,
                  style: TextStyle(
                    color: AppColors.cyanAccent,
                    fontSize: 11,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Copiar al portapapeles'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: jsonStr));
              // H-11 (M6/M9): los landmarks son biometricos; el portapapeles se limpia solo a los 30 s.
              Future.delayed(const Duration(seconds: 30), () async {
                final current = await Clipboard.getData(Clipboard.kTextPlain);
                if (current?.text == jsonStr) {
                  await Clipboard.setData(const ClipboardData(text: ''));
                }
              });
              if (!ctx.mounted || !mounted) return;
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                      'Copiado. El portapapeles se limpiará en 30 segundos.'),
                  backgroundColor: Color(0xFF00C853),
                ),
              );
            },
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cerrar',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }

  Future<void> _importDictionary(DictionaryViewModel vm) async {
    final textController = TextEditingController();

    final analyses = await showDialog<List<ImportCandidateAnalysis>>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Importar Diccionario JSON',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pega el contenido JSON para revisar y elegir qué señas importar:',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              maxLines: 6,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontFamily: 'monospace',
              ),
              decoration: InputDecoration(
                hintText: '{\n  "format": "LSC_OFFLINE_DICTIONARY",\n  ...\n}',
                hintStyle: TextStyle(color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.glassBorder),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: Text('Cancelar',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.cyanAccent,
              foregroundColor: AppColors.onAccent,
            ),
            onPressed: () {
              try {
                final parsed = vm.analyzeImportJson(textController.text);
                if (parsed.isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('No se encontraron señas válidas en el JSON.'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }
                Navigator.of(ctx).pop(parsed);
              } catch (e) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: Text('Error al analizar JSON: $e'),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              }
            },
            child: const Text('Analizar JSON'),
          ),
        ],
      ),
    );

    if (analyses == null || analyses.isEmpty || !mounted) return;

    final selectedIndices = <int>{
      for (int i = 0; i < analyses.length; i++) i,
    };

    final confirmImport = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            'Seleccionar señas a importar',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    TextButton(
                      onPressed: () => setDialogState(() {
                        for (int i = 0; i < analyses.length; i++) {
                          selectedIndices.add(i);
                        }
                      }),
                      child: const Text('Todas'),
                    ),
                    TextButton(
                      onPressed: () => setDialogState(() {
                        selectedIndices
                          ..clear()
                          ..addAll([
                            for (int i = 0; i < analyses.length; i++)
                              if (!analyses[i].hasAnyWarning) i,
                          ]);
                      }),
                      child: const Text('Sin conflictos'),
                    ),
                    TextButton(
                      onPressed: () => setDialogState(selectedIndices.clear),
                      child: const Text('Ninguna'),
                    ),
                  ],
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 290),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: analyses.length,
                    itemBuilder: (_, idx) {
                      final item = analyses[idx];
                      final s = item.sign;
                      final warnings = <String>[];
                      if (item.hasNameCollision) {
                        final nm = item.nameMatches.first;
                        warnings.add(
                          nm.isExactNormalized
                              ? 'Nombre equivalente a "${nm.existingSign.word}"'
                              : 'Nombre parecido a "${nm.existingSign.word}"',
                        );
                      }
                      if (item.hasGestureCollision) {
                        final gm = item.similarityReport.closestMatch!;
                        warnings.add(
                          '${gm.similarityPercent}% similar en gesto a "${gm.existingSign.word}"',
                        );
                      }

                      return CheckboxListTile(
                        dense: true,
                        activeColor: AppColors.cyanAccent,
                        value: selectedIndices.contains(idx),
                        onChanged: (val) => setDialogState(() {
                          if (val == true) {
                            selectedIndices.add(idx);
                          } else {
                            selectedIndices.remove(idx);
                          }
                        }),
                        title: Text(
                          s.word,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          warnings.isEmpty
                              ? '${s.category} · ${s.isBimanual ? "2 Manos" : "1 Mano"}'
                              : warnings.join(' · '),
                          style: TextStyle(
                            color: warnings.isEmpty
                                ? AppColors.textSecondary
                                : AppColors.amberWarning,
                            fontSize: 11,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Cancelar',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.cyanAccent,
                foregroundColor: AppColors.onAccent,
              ),
              onPressed: selectedIndices.isEmpty
                  ? null
                  : () => Navigator.of(ctx).pop(true),
              child: Text('Importar (${selectedIndices.length})'),
            ),
          ],
        ),
      ),
    );

    if (confirmImport == true && mounted) {
      final toImport = [
        for (final i in selectedIndices) analyses[i].sign,
      ];
      final count = await vm.importSelectedSigns(toImport);
      await _syncOtherTabs();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Se importaron $count señas al diccionario'),
          backgroundColor: const Color(0xFF00C853),
        ),
      );
    }
  }

  Future<void> _confirmDelete(DictionaryViewModel vm, RecordedSign sign) async {
    bool checked = false;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            '¿Eliminar seña "${sign.word}"?',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Esta acción eliminará permanentemente la seña del diccionario local.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.redError,
                value: checked,
                onChanged: (val) =>
                    setDialogState(() => checked = val ?? false),
                title: Text(
                  'Confirmo que deseo eliminar esta seña',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Cancelar',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.redError,
                foregroundColor: Colors.white,
              ),
              onPressed: checked ? () => Navigator.of(ctx).pop(true) : null,
              child: const Text('Eliminar'),
            ),
          ],
        ),
      ),
    );

    if (confirm != true || !mounted) return;
    await vm.deleteSign(sign.id);
    await _syncOtherTabs();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Seña "${sign.word}" eliminada'),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DictionaryViewModel>();
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final signs = vm.filteredSigns;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.cyanAccent,
        foregroundColor: AppColors.onAccent,
        icon: const Icon(Icons.add_a_photo_rounded),
        label: const Text(
          'Grabar Seña',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        onPressed: _openRecorder,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(20, 80, 20, bottomPadding + 90),
              children: [
                // Barra de herramientas: Contador de palabras y botones Exportar / Importar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${vm.allSigns.length} activas (${vm.allSignsIncludingDisabled.length} total)',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Exportar JSON',
                          icon: Icon(Icons.file_upload_outlined, color: AppColors.cyanAccent),
                          onPressed: vm.allSignsIncludingDisabled.isEmpty
                              ? null
                              : () => _exportDictionary(vm),
                        ),
                        IconButton(
                          tooltip: 'Importar JSON',
                          icon: Icon(Icons.file_download_outlined, color: AppColors.cyanAccent),
                          onPressed: () => _importDictionary(vm),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Barra de Búsqueda
                TextField(
                  controller: _searchController,
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Buscar por seña o categoría...',
                    hintStyle: TextStyle(color: AppColors.textSecondary),
                    prefixIcon: Icon(Icons.search_rounded, color: AppColors.textSecondary),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear_rounded, color: AppColors.textSecondary),
                            onPressed: () {
                              _searchController.clear();
                              vm.setSearchQuery('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surfaceGlass,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: AppColors.glassBorder),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onChanged: (val) => vm.setSearchQuery(val),
                ),

                const SizedBox(height: 12),

                // Filtros Rápidos (Categorías y Manos)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // Filtro Manos
                      ChoiceChip(
                        label: const Text('Todas'),
                        selected: vm.selectedHandsFilter == null,
                        selectedColor: AppColors.cyanAccent,
                        labelStyle: TextStyle(
                          color: vm.selectedHandsFilter == null
                              ? AppColors.onAccent
                              : AppColors.textPrimary,
                          fontSize: 12,
                        ),
                        onSelected: (_) => vm.setSelectedHandsFilter(null),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('1 Mano'),
                        selected: vm.selectedHandsFilter == 1,
                        selectedColor: AppColors.cyanAccent,
                        labelStyle: TextStyle(
                          color: vm.selectedHandsFilter == 1
                              ? AppColors.onAccent
                              : AppColors.textPrimary,
                          fontSize: 12,
                        ),
                        onSelected: (_) => vm.setSelectedHandsFilter(1),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('2 Manos'),
                        selected: vm.selectedHandsFilter == 2,
                        selectedColor: AppColors.cyanAccent,
                        labelStyle: TextStyle(
                          color: vm.selectedHandsFilter == 2
                              ? AppColors.onAccent
                              : AppColors.textPrimary,
                          fontSize: 12,
                        ),
                        onSelected: (_) => vm.setSelectedHandsFilter(2),
                      ),
                      const SizedBox(width: 12),
                      Container(height: 20, width: 1, color: AppColors.glassBorder),
                      const SizedBox(width: 12),

                      // Filtro Categorías
                      ...vm.categories.map((cat) {
                        final isSel = vm.selectedCategory.toLowerCase() == cat.toLowerCase();
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: isSel,
                            selectedColor: AppColors.surfaceGlass,
                            side: BorderSide(
                              color: isSel ? AppColors.cyanAccent : AppColors.glassBorder,
                            ),
                            labelStyle: TextStyle(
                              color: isSel ? AppColors.cyanAccent : AppColors.textSecondary,
                              fontSize: 12,
                            ),
                            onSelected: (_) => vm.setSelectedCategory(cat),
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Lista de Señas o Estado Vacío
                if (vm.allSigns.isEmpty)
                  _buildEmptyState(context)
                else if (signs.isEmpty)
                  _buildNoResultsState()
                else
                  ...signs.map((sign) => _buildSignCard(context, vm, sign)),
              ],
            ),
          ),

          // Barra Superior Flotante Glassmorphism
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: GlassTopBar(
              title: 'Diccionario LSC',
              subtitle: 'Laboratorio y Banco de Señas Offline',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surfaceGlass,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.cyanAccent.withValues(alpha: 0.12),
            ),
            child: Icon(Icons.menu_book_rounded, color: AppColors.cyanAccent, size: 36),
          ),
          const SizedBox(height: 16),
          Text(
            '0 palabras en el diccionario',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'El sistema inicia en limpio. Comienza grabando tus propias señas desde la cámara con procesamiento offline y validación de calidad.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.cyanAccent,
              foregroundColor: AppColors.onAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _openRecorder,
            icon: const Icon(Icons.videocam_rounded),
            label: const Text('Grabar Primera Seña'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Container(
      padding: const EdgeInsets.all(32),
      alignment: Alignment.center,
      child: Text(
        'No se encontraron señas con los filtros seleccionados.',
        style: TextStyle(color: AppColors.textSecondary),
      ),
    );
  }

  Widget _buildSignCard(BuildContext context, DictionaryViewModel vm, RecordedSign sign) {
    final pct = (sign.detectionRate * 100).toStringAsFixed(1);
    final durationSec = (sign.frameCount / sign.fps).toStringAsFixed(1);
    final isDisabled = vm.isSignDisabled(sign.id);

    return Opacity(
      opacity: isDisabled ? 0.55 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceGlass,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDisabled ? AppColors.textMuted.withValues(alpha: 0.35) : AppColors.glassBorder,
          ),
        ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => RecordedSignPlaybackDialog.show(context, sign),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Ícono de reproducción esqueleto
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.cyanAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    color: AppColors.cyanAccent,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),

                // Información central
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              sign.word,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (sign.isPreloaded) ...[
                            const SizedBox(width: 8),
                            const PreloadedSignBadge(compact: true),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black26,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              sign.category,
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.cyanAccent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              sign.isBimanual ? '2 Manos' : '1 Mano',
                              style: TextStyle(
                                color: AppColors.cyanAccent,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$durationSec s (${sign.frameCount} fr)',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Controles: estado habilitado/deshabilitado y eliminar
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0x3300C853),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$pct%',
                            style: const TextStyle(
                              color: Color(0xFF00E676),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: isDisabled ? 'Habilitar seña' : 'Deshabilitar seña',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            isDisabled
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: isDisabled
                                ? AppColors.textMuted
                                : AppColors.mintGreen,
                            size: 20,
                          ),
                          onPressed: () async {
                            await vm.setSignDisabled(sign.id, !isDisabled);
                            await _syncOtherTabs();
                          },
                        ),
                        if (!sign.isPreloaded)
                          IconButton(
                            tooltip: 'Eliminar seña',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.delete_outline_rounded,
                                color: AppColors.redError, size: 20),
                            onPressed: () => _confirmDelete(vm, sign),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
