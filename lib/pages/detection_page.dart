import 'package:sign_language/widgets/localized_material.dart';

import '../models/history_item.dart';
import '../services/sign_classifier.dart';
import '../screens/camera_screen.dart';
import '../screens/upload_screen.dart';

/// Vertical gap between the status bar and the detection selector overlay.
const double detectionOverlayGap = 8;

/// Height reserved for the detection selector overlay inside the camera view.
const double detectionOverlayHeight = 52;

class DetectionPage extends StatefulWidget {
  const DetectionPage({
    super.key,
    this.cameraEnabled = true,
    this.initialTab = 0,
    this.onResultSaved,
    this.onBusyChanged,
    this.onCameraActiveChanged,
  });

  final bool cameraEnabled;
  final int initialTab;
  final Future<void> Function(HistoryItem)? onResultSaved;
  final ValueChanged<bool>? onBusyChanged;
  final ValueChanged<bool>? onCameraActiveChanged;

  @override
  State<DetectionPage> createState() => _DetectionPageState();
}

class _DetectionPageState extends State<DetectionPage> {
  late int _selectedTab = widget.initialTab;
  bool _busy = false;
  SignModel _selectedModel = SignModel.svmHog;

  void _setBusy(bool value) {
    if (!mounted || value == _busy) return;
    setState(() => _busy = value);
    widget.onBusyChanged?.call(value);
  }

  void _setTab(int tab) {
    setState(() => _selectedTab = tab);
    widget.onCameraActiveChanged?.call(tab != 2);
  }

  @override
  Widget build(BuildContext context) {
    final isCamera = _selectedTab != 2;
    final colors = Theme.of(context).colorScheme;
    final selector = SegmentedButton<int>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: 0,
          icon: Icon(Icons.videocam_rounded),
          label: Text('Video'),
        ),
        ButtonSegment(
          value: 1,
          icon: Icon(Icons.camera_alt_rounded),
          label: Text('Foto'),
        ),
        ButtonSegment(
          value: 2,
          icon: Icon(Icons.photo_library_rounded),
          label: Text('Upload'),
        ),
      ],
      selected: {_selectedTab},
      onSelectionChanged: _busy
          ? null
          : (selection) => _setTab(selection.single),
      style: ButtonStyle(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Color(0xFF2864F0)
              : colors.surfaceContainerHighest,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : colors.onSurfaceVariant,
        ),
        side: const WidgetStatePropertyAll(
          BorderSide(color: Colors.transparent),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );

    if (!isCamera) {
      final lightTheme = ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2864F0)),
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        fontFamily: 'Roboto',
        useMaterial3: true,
      );
      return Theme(
        data: lightTheme,
        child: ColoredBox(
          color: const Color(0xFFF5F5F5),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: selector,
                ),
                Expanded(
                  child: UploadScreen(
                    onResultSaved: widget.onResultSaved,
                    onBusyChanged: _setBusy,
                    selectedModel: _selectedModel,
                    onModelChanged: (model) =>
                        setState(() => _selectedModel = model),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        CameraScreen(
          // Keep one lifecycle queue while switching between camera modes.
          key: const ValueKey('detection-camera'),
          cameraEnabled: widget.cameraEnabled,
          photoMode: _selectedTab == 1,
          topOverlayHeight: detectionOverlayHeight,
          onResultSaved: widget.onResultSaved,
          onBusyChanged: _setBusy,
          selectedModel: _selectedModel,
          onModelChanged: (model) => setState(() => _selectedModel = model),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + detectionOverlayGap,
          left: 16,
          right: 16,
          child: Center(child: selector),
        ),
      ],
    );
  }
}
