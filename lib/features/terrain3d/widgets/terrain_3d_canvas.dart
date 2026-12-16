import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../data/terrain_mesh_builder.dart';
import '../domain/terrain_models.dart';
import 'terrain_painter.dart';

/// Kanvas 3D interaktif: satu jari memutar, pinch/scroll memperbesar,
/// dua jari vertikal mengatur sudut pandang.
class Terrain3DCanvas extends StatefulWidget {
  final TerrainGeometry geometry;
  final TerrainCamera camera;
  final KrbDrape drape;
  final bool showKrb;
  final bool isDark;
  final ValueChanged<TerrainCamera> onCameraChanged;

  const Terrain3DCanvas({
    super.key,
    required this.geometry,
    required this.camera,
    required this.drape,
    required this.isDark,
    required this.onCameraChanged,
    this.showKrb = true,
  });

  @override
  State<Terrain3DCanvas> createState() => _Terrain3DCanvasState();
}

class _Terrain3DCanvasState extends State<Terrain3DCanvas> {
  Offset _lastFocalPoint = Offset.zero;
  double _lastScale = 1;
  bool _interacting = false;
  Timer? _settleTimer;

  @override
  void dispose() {
    _settleTimer?.cancel();
    super.dispose();
  }

  void _markInteracting() {
    if (!_interacting) {
      setState(() => _interacting = true);
    }
    _settleTimer?.cancel();
    _settleTimer = Timer(const Duration(milliseconds: 160), () {
      if (mounted) setState(() => _interacting = false);
    });
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _lastFocalPoint = details.localFocalPoint;
    _lastScale = 1;
    _markInteracting();
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    final delta = details.localFocalPoint - _lastFocalPoint;
    _lastFocalPoint = details.localFocalPoint;
    _markInteracting();

    var camera = widget.camera;
    if (details.pointerCount >= 2) {
      final scaleDelta = _lastScale == 0 ? 1.0 : details.scale / _lastScale;
      _lastScale = details.scale;
      camera = camera.copyWith(
        zoom: camera.zoom * scaleDelta,
        pitch: camera.pitch - delta.dy * 0.004,
      );
    } else {
      camera = camera.copyWith(
        yaw: camera.yaw - delta.dx * 0.0075,
        pitch: camera.pitch + delta.dy * 0.005,
      );
    }

    widget.onCameraChanged(camera);
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      final factor = math.exp(-event.scrollDelta.dy * 0.0016);
      widget.onCameraChanged(
        widget.camera.copyWith(zoom: widget.camera.zoom * factor),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerSignal: _handlePointerSignal,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: _handleScaleStart,
        onScaleUpdate: _handleScaleUpdate,
        onScaleEnd: (_) => _markInteracting(),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: TerrainPainter(
              geometry: widget.geometry,
              camera: widget.camera,
              drape: widget.drape,
              isDark: widget.isDark,
              showKrb: widget.showKrb,
              // Setengah resolusi segitiga selama gestur agar tetap lancar.
              stride: _interacting ? 2 : 1,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}
