import 'dart:io';

import 'package:sign_language/widgets/localized_material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/history_item.dart';
import '../models/sign_prediction.dart';
import '../services/sign_classifier.dart';

const _modelSelectionBlue = Color(0xFF2864F0);

class UploadScreen extends StatefulWidget {
  const UploadScreen({
    super.key,
    this.onResultSaved,
    this.onBusyChanged,
    this.selectedModel = SignModel.svmHog,
    this.onModelChanged,
    this.pickFiles,
    this.classifyFile,
    this.saveImage,
  });

  final Future<void> Function(HistoryItem)? onResultSaved;
  final ValueChanged<bool>? onBusyChanged;
  final SignModel selectedModel;
  final ValueChanged<SignModel>? onModelChanged;
  final Future<List<XFile>> Function(bool multiple)? pickFiles;
  final Future<SignPrediction> Function(String path)? classifyFile;
  final Future<String> Function(XFile file)? saveImage;

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _picker = ImagePicker();
  final _results = <_UploadResult>[];
  bool _isProcessing = false;
  int? _replacingIndex;
  bool _multipleImages = false;
  late SignModel _selectedModel = widget.selectedModel;

  @override
  void didUpdateWidget(covariant UploadScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedModel != widget.selectedModel) {
      _selectedModel = widget.selectedModel;
    }
  }

  void _setBusy(bool value) {
    if (!mounted) return;
    setState(() => _isProcessing = value);
    widget.onBusyChanged?.call(value);
  }

  Future<List<XFile>> _pickFiles(bool multiple) async {
    if (multiple) {
      return _picker.pickMultiImage(requestFullMetadata: false);
    }
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    return file == null ? [] : [file];
  }

  Future<String> _saveImage(XFile file) async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = await Directory('${documents.path}/uploads')
        .create(recursive: true);
    // Preserve the original bytes and extension; the decoder handles EXIF.
    final extension = file.name.contains('.')
        ? file.name.split('.').last.toLowerCase()
        : 'jpg';
    final safeExtension = RegExp(r'^[a-z0-9]{1,8}$').hasMatch(extension)
        ? extension
        : 'jpg';
    final path =
        '${directory.path}/upload_${DateTime.now().microsecondsSinceEpoch}.$safeExtension';
    await file.saveTo(path);
    return path;
  }

  Future<void> _showModelPicker() async {
    if (_isProcessing) return;
    var selectedModel = _selectedModel;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final colors = Theme.of(context).colorScheme;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Model AI',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pilih model yang digunakan untuk deteksi isyarat.',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 18),
                for (final model in SignModel.values) ...[
                  _UploadModelOption(
                    key: ValueKey('upload-model-option-${model.id}'),
                    model: model,
                    selected: selectedModel == model,
                    onTap: () => setSheetState(() => selectedModel = model),
                  ),
                  if (model != SignModel.values.last)
                    const SizedBox(height: 10),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('upload-model-confirm'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _modelSelectionBlue,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      setState(() {
                        if (_selectedModel != selectedModel) {
                          _selectedModel = selectedModel;
                          _results.clear();
                        }
                      });
                      widget.onModelChanged?.call(selectedModel);
                      Navigator.of(sheetContext).pop();
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Gunakan Model Terpilih'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<_UploadResult> _classifyResult(XFile file, SignModel model) async {
    var path = file.path;
    SignPrediction prediction;
    try {
      prediction =
          await (widget.classifyFile ??
              (path) => SignClassifier.instance.classifyUploadFile(
                path,
                model: model,
              ))(path);
    } catch (failure, stack) {
      debugPrint('Upload classify error ($path): $failure\n$stack');
      return _UploadResult(path: path, error: '$failure');
    }

    String? historyError;
    if (mounted && prediction.accepted && widget.onResultSaved != null) {
      try {
        path = await (widget.saveImage ?? _saveImage)(file);
        if (mounted) {
          await widget.onResultSaved!(
            HistoryItem.fromDetection(
              gesture: prediction.label,
              confidence: prediction.confidence,
              source: 'upload',
              modelId: model.id,
              imagePath: path,
            ),
          );
        }
      } catch (failure, stack) {
        debugPrint('Upload save/history error ($path): $failure\n$stack');
        historyError = 'Riwayat belum tersimpan: $failure';
      }
    }
    return _UploadResult(
      path: path,
      prediction: prediction,
      historyError: historyError,
    );
  }

  Future<void> _pickAndClassify(bool multiple, {int? replaceIndex}) async {
    if (_isProcessing) return;
    final model = _selectedModel;
    _setBusy(true);
    try {
      final files = await (widget.pickFiles ?? _pickFiles)(multiple);
      if (!mounted || files.isEmpty) return;

      if (replaceIndex != null) {
        setState(() => _replacingIndex = replaceIndex);
        final result = await _classifyResult(files.first, model);
        if (mounted) setState(() => _results[replaceIndex] = result);
        return;
      }

      setState(_results.clear);
      for (final file in files) {
        if (!mounted) return;
        final result = await _classifyResult(file, model);
        if (!mounted) return;
        setState(() => _results.add(result));
      }
    } catch (failure, stack) {
      debugPrint('Upload pick/batch error: $failure\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tidak dapat membuka gambar: $failure')),
        );
      }
    } finally {
      _replacingIndex = null;
      if (mounted) _setBusy(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final ink = colors.onSurface;
    const blue = _modelSelectionBlue;
    final accentBlue = isDarkMode ? colors.primary : blue;
    return ColoredBox(
      color: colors.surface,
      child: CustomScrollView(
        key: const PageStorageKey('upload'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Uji Gambar',
                          style: TextStyle(
                            color: ink,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? colors.primaryContainer
                              : const Color(0xFFEAF0FF),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.info_outline_rounded,
                          color: isDarkMode
                              ? colors.onPrimaryContainer
                              : accentBlue,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pilih foto tangan untuk menguji deteksi abjad isyarat. Pastikan posisi jari jelas dan pencahayaan cukup.',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _UploadActiveModelCard(
                    model: _selectedModel.name,
                    onTap: _isProcessing ? null : _showModelPicker,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _multipleImages
                                ? colors.surface
                                : blue,
                            foregroundColor: _multipleImages
                                ? ink
                                : Colors.white,
                            minimumSize: const Size(0, 52),
                            side: BorderSide(
                              color: _multipleImages
                                  ? colors.outlineVariant
                                  : Colors.transparent,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          onPressed: _isProcessing
                              ? null
                              : () => setState(() => _multipleImages = false),
                          icon: const Icon(Icons.image_outlined),
                          label: const Text('Satu gambar'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _multipleImages
                                ? blue
                                : colors.surface,
                            foregroundColor: _multipleImages
                                ? Colors.white
                                : ink,
                            minimumSize: const Size(0, 52),
                            side: BorderSide(
                              color: _multipleImages
                                  ? Colors.transparent
                                  : colors.outlineVariant,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          onPressed: _isProcessing
                              ? null
                              : () => setState(() => _multipleImages = true),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Banyak gambar'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      border: Border.all(color: colors.outlineVariant),
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lightbulb_rounded,
                          color: Color(0xFFE7A514),
                          size: 22,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tips hasil akurat',
                                style: TextStyle(
                                  color: colors.onSecondaryContainer,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Jauhkan tangan dari wajah dan badan. Tampilkan semua jari dengan cahaya merata.',
                                style: TextStyle(
                                  color: colors.onSecondaryContainer,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isProcessing && _replacingIndex == null) ...[
                    const SizedBox(height: 18),
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    Text('Memproses gambar ${_results.length + 1}...'),
                  ],
                ],
              ),
            ),
          ),
          if (_results.isEmpty && !_isProcessing)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyUploadState(
                isProcessing: _isProcessing,
                multipleImages: _multipleImages,
                onTap: _isProcessing
                    ? null
                    : () => _pickAndClassify(_multipleImages),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              sliver: SliverList.list(
                children: [
                  _UploadSummary(results: _results),
                  const SizedBox(height: 14),
                  _UploadActionButton(
                    isProcessing: _isProcessing,
                    multipleImages: _multipleImages,
                    onTap: _isProcessing
                        ? null
                        : () => _pickAndClassify(_multipleImages),
                  ),
                  const SizedBox(height: 14),
                  for (var index = 0; index < _results.length; index++) ...[
                    _ResultCard(
                      result: _results[index],
                      index: index,
                      isReplacing: _replacingIndex == index,
                      onReplace: _isProcessing || _results[index].accepted
                          ? null
                          : () => _pickAndClassify(false, replaceIndex: index),
                    ),
                    if (index < _results.length - 1) const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _UploadResult {
  const _UploadResult({
    required this.path,
    this.prediction,
    this.error,
    this.historyError,
  });
  final String path;
  final SignPrediction? prediction;
  final String? error;
  final String? historyError;
  bool get accepted => prediction?.accepted == true;
}

class _UploadModelOption extends StatelessWidget {
  const _UploadModelOption({
    super.key,
    required this.model,
    required this.selected,
    required this.onTap,
  });

  final SignModel model;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final accent = isDarkMode ? colors.primary : _modelSelectionBlue;
    return Material(
      color: selected
          ? colors.primaryContainer.withValues(alpha: 0.55)
          : colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.memory_rounded, color: accent, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.name,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '24 huruf statis • Deteksi di perangkat',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UploadActiveModelCard extends StatelessWidget {
  const _UploadActiveModelCard({required this.onTap, required this.model});

  final VoidCallback? onTap;
  final String model;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final accent = isDarkMode ? colors.primary : _modelSelectionBlue;
    return Material(
      color: isDarkMode
          ? colors.surfaceContainerLow
          : colors.surface.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const ValueKey('upload-model-selector'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(Icons.memory_rounded, color: accent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MODEL AI',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'LatihIsyarat $model',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.expand_more_rounded, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _UploadSummary extends StatelessWidget {
  const _UploadSummary({required this.results});
  final List<_UploadResult> results;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final letters = results
        .where((result) => result.accepted)
        .map((result) => result.prediction!.label)
        .join();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDarkMode ? colors.primaryContainer : const Color(0xFFEAF0FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'URUTAN HASIL TANPA SPASI',
            style: TextStyle(
              color: isDarkMode
                  ? colors.onSurfaceVariant
                  : const Color(0xFF7585A2),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            letters.isEmpty ? 'Belum ada hasil yang cukup yakin' : letters,
            key: const ValueKey('upload-letters'),
            style: TextStyle(
              color: isDarkMode
                  ? colors.onPrimaryContainer
                  : const Color(0xFF2864F0),
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.index,
    required this.isReplacing,
    this.onReplace,
  });
  final _UploadResult result;
  final int index;
  final bool isReplacing;
  final VoidCallback? onReplace;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final prediction = result.prediction;
    final accepted = result.accepted;
    final confidence = prediction?.confidence;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? colors.surfaceContainerLow : Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120E2343),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: SizedBox(
                  width: 82,
                  height: 104,
                  child: Image.file(
                    File(result.path),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: colors.primaryContainer,
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: colors.onPrimaryContainer,
                        size: 34,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Gambar ${index + 1}',
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(
                          accepted
                              ? Icons.check_circle_outline_rounded
                              : Icons.info_outline_rounded,
                          color: accepted
                              ? (isDarkMode
                                  ? const Color(0xFF6FE3B9)
                                  : const Color(0xFF00B982))
                              : (isDarkMode
                                  ? const Color(0xFFFFD580)
                                  : const Color(0xFFE3A21A)),
                          size: 22,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'HASIL DETEKSI',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    if (prediction == null)
                      Text(
                        'Gagal memproses: ${result.error}',
                        style: TextStyle(
                          color: isDarkMode
                              ? colors.error
                              : const Color(0xFFC43D3D),
                        ),
                      )
                    else ...[
                      Text(
                        accepted
                            ? prediction.label
                            : 'Belum yakin (${prediction.label})',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        confidence != null
                            ? 'Keyakinan ${prediction.confidenceText}'
                            : accepted
                            ? 'Prediksi crop sepakat'
                            : 'Prediksi belum cukup kuat',
                        style: TextStyle(
                          color: accepted
                              ? (isDarkMode
                                  ? const Color(0xFF6FE3B9)
                                  : const Color(0xFF00A879))
                              : (isDarkMode
                                  ? const Color(0xFFFFD580)
                                  : const Color(0xFFAE7010)),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (confidence != null) ...[
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: LinearProgressIndicator(
                            value: confidence.clamp(0.0, 1.0).toDouble(),
                            minHeight: 6,
                            backgroundColor: colors.surfaceContainerHighest,
                            color: accepted
                                ? (isDarkMode
                                    ? const Color(0xFF6FE3B9)
                                    : const Color(0xFF13B986))
                                : (isDarkMode
                                    ? const Color(0xFFFFD580)
                                    : const Color(0xFFE5AA33)),
                          ),
                        ),
                      ],
                      if (result.historyError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          result.historyError!,
                          style: TextStyle(
                            color: isDarkMode
                                ? colors.error
                                : const Color(0xFFC43D3D),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (!accepted) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Ambil ulang foto dengan seluruh jari terlihat, lalu pilih foto barunya.',
                style: TextStyle(
                  color: isDarkMode
                      ? const Color(0xFFFFD580)
                      : const Color(0xFFAE7010),
                  fontSize: 12,
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: ValueKey('upload-replace-$index'),
                onPressed: onReplace,
                icon: const Icon(Icons.image_outlined),
                label: Text(isReplacing ? 'Memproses foto...' : 'Ganti foto'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyUploadState extends StatelessWidget {
  const _EmptyUploadState({
    required this.isProcessing,
    required this.multipleImages,
    required this.onTap,
  });

  final bool isProcessing;
  final bool multipleImages;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
            decoration: BoxDecoration(
              color: isDarkMode ? colors.surfaceContainerLow : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: colors.outlineVariant, width: 1.5),
            ),
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(
                    Icons.add_photo_alternate_outlined,
                    color: colors.onPrimaryContainer,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 13),
                Text(
                  'Upload Foto Isyarat',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Pilih foto tangan dari galeri untuk mulai mendeteksi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                _UploadActionButton(
                  isProcessing: isProcessing,
                  multipleImages: multipleImages,
                  onTap: onTap,
                ),
                const SizedBox(height: 10),
                Text(
                  'JPG, PNG, dan format gambar yang didukung',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UploadActionButton extends StatelessWidget {
  const _UploadActionButton({
    required this.isProcessing,
    required this.multipleImages,
    required this.onTap,
  });

  final bool isProcessing;
  final bool multipleImages;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF2864F0),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
        icon: Icon(
          isProcessing
              ? Icons.hourglass_top_rounded
              : Icons.folder_open_rounded,
        ),
        label: Text(
          isProcessing
              ? 'Memproses gambar...'
              : multipleImages
              ? 'Pilih banyak gambar'
              : 'Pilih gambar tangan',
        ),
      ),
    );
  }
}
