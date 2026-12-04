// STAGE 3: full-screen camera using the official `camera` package.
// Returns the photo as bytes (Uint8List) with Navigator.pop,
// or null if the user closes it.
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'theme.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  /// Opens the camera and returns the photo bytes (or null).
  static Future<Uint8List?> takePhoto(BuildContext context) => Navigator.of(
    context,
  ).push<Uint8List>(MaterialPageRoute(builder: (_) => const CameraScreen()));

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _index = 0; // which camera (back / front)
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start(0);
  }

  /// Opens camera number [index] and shows its preview.
  Future<void> _start(int index) async {
    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_cameras.isEmpty) {
        setState(() => _error = 'No camera found on this device.');
        return;
      }
      // Start with the back camera (the first one can be the selfie camera).
      final back = _cameras.indexWhere(
            (cam) => cam.lensDirection == CameraLensDirection.back,
      );
      if (back >= 0) index = back;

      final old = _controller;
      setState(() => _controller = null);
      await old?.dispose();

      final c = CameraController(
        _cameras[index],
        ResolutionPreset.high, // about 1280x720: good quality, small file
        enableAudio: false, // photos only, so no microphone permission
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await c.initialize(); // asks for camera permission the first time
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _controller = c;
        _index = index;
        _error = null;
      });
    } on CameraException catch (e) {
      setState(
            () => _error = e.code == 'CameraAccessDenied'
            ? 'Camera permission was denied. Allow it in Settings > Apps.'
            : 'Camera error: ${e.description ?? e.code}',
      );
    }
  }

  Future<void> _capture() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized || _busy) return;
    setState(() => _busy = true);
    try {
      final XFile file = await c.takePicture();
      final bytes = await file.readAsBytes();
      if (mounted) Navigator.pop(context, bytes);
    } on CameraException catch (e) {
      setState(() {
        _busy = false;
        _error = 'Could not take photo: ${e.description ?? e.code}';
      });
    }
  }
  // Free the camera when the app goes to the background, reopen on return.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (state == AppLifecycleState.inactive && c != null) {
      _controller = null;
      c.dispose();
    } else if (state == AppLifecycleState.resumed && _controller == null) {
      _start(_index);
    }
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 14, bottom: 12),
              child: Eyebrow('Frame your whole fit', color: Colors.white70),
            ),
            Expanded(
              child: Center(
                child: _error != null
                    ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                )
                    : (c == null || !c.value.isInitialized)
                    ? const CircularProgressIndicator()
                    : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: CameraPreview(c),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: 'Close',
                    iconSize: 32,
                    color: Colors.white,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                  // Shutter button
                  GestureDetector(
                    onTap: _capture,
                    child: Container(
                      width: 76,
                      height: 76,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _busy ? Colors.white38 : Colors.white,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Switch camera',
                    iconSize: 32,
                    color: Colors.white,
                    icon: const Icon(Icons.cameraswitch),
                    onPressed: _cameras.length < 2
                        ? null
                        : () => _start((_index + 1) % _cameras.length),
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