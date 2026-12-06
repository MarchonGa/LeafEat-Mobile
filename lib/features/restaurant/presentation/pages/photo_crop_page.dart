import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class PhotoCropPage extends StatefulWidget {
  const PhotoCropPage({required this.bytes, super.key});
  final Uint8List bytes;
  @override
  State<PhotoCropPage> createState() => _PhotoCropPageState();
}

class _PhotoCropPageState extends State<PhotoCropPage> {
  ui.Image? image;
  double? ratio;
  double zoom = 1, x = .5, y = .5;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) { frame.image.dispose(); return; }
      setState(() => image = frame.image);
    } catch (_) {
      if (mounted) setState(() => error = 'Não foi possível abrir a foto.');
    }
  }

  Rect get crop {
    final w = image!.width.toDouble(), h = image!.height.toDouble();
    final aspect = ratio ?? w / h;
    final cw = math.min(w, h * aspect) / zoom;
    final ch = cw / aspect;
    return Rect.fromLTWH((w - cw) * x, (h - ch) * y, cw, ch);
  }

  Future<void> _rotate() async {
    final old = image!;
    setState(() => busy = true);
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.translate(old.height.toDouble(), 0);
      canvas.rotate(math.pi / 2);
      canvas.drawImage(old, Offset.zero, Paint());
      final picture = recorder.endRecording();
      final next = await picture.toImage(old.height, old.width);
      picture.dispose();
      if (!mounted) { next.dispose(); return; }
      setState(() { image = next; x = y = .5; zoom = 1; });
      old.dispose();
    } catch (_) {
      if (mounted) setState(() => error = 'Não foi possível girar a foto.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _finish() async {
    setState(() => busy = true);
    try {
      final rect = crop;
      final scale = math.min(1.0, 1800 / math.max(rect.width, rect.height));
      final w = math.max(1, (rect.width * scale).round());
      final h = math.max(1, (rect.height * scale).round());
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawImageRect(image!, rect, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..filterQuality = FilterQuality.high);
      final picture = recorder.endRecording();
      final output = await picture.toImage(w, h);
      picture.dispose();
      final data = await output.toByteData(format: ui.ImageByteFormat.png);
      output.dispose();
      if (!mounted) return;
      if (data == null) throw StateError('Imagem vazia');
      Navigator.of(context).pop(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } catch (_) {
      if (mounted) setState(() => error = 'Não foi possível recortar a foto.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() { image?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Editar foto'), actions: [
      TextButton(onPressed: image == null || busy ? null : _finish, child: const Text('Concluir')),
    ]),
    body: image == null
        ? Center(child: error == null ? const CircularProgressIndicator() : Text(error!))
        : SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
          if (error != null) Text(error!),
          SizedBox(height: 300, child: Center(child: AspectRatio(
            aspectRatio: crop.width / crop.height,
            child: GestureDetector(
              onPanUpdate: busy ? null : (details) => setState(() {
                x = (x - details.delta.dx / 150).clamp(0.0, 1.0).toDouble();
                y = (y - details.delta.dy / 150).clamp(0.0, 1.0).toDouble();
              }),
              child: CustomPaint(painter: _CropPreview(image!, crop)),
            ),
          ))),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            for (final option in <(String, double?)>[('Original', null), ('1:1', 1), ('4:3', 4/3), ('16:9', 16/9), ('3:4', 3/4)])
              ChoiceChip(label: Text(option.$1), selected: ratio == option.$2,
                onSelected: busy ? null : (_) => setState(() { ratio = option.$2; zoom = 1; x = y = .5; })),
          ]),
          const Text('Proporção livre'),
          Slider(value: (ratio ?? image!.width / image!.height).clamp(.5, 2.5).toDouble(), min: .5, max: 2.5,
            onChanged: busy ? null : (value) => setState(() => ratio = value)),
          const Text('Zoom'),
          Slider(value: zoom, min: 1, max: 4, onChanged: busy ? null : (value) => setState(() => zoom = value)),
          const Text('Arraste a imagem para ajustar o enquadramento.'),
          Row(children: [
            TextButton.icon(onPressed: busy ? null : _rotate, icon: const Icon(Icons.rotate_right), label: const Text('Girar')),
            TextButton.icon(onPressed: busy ? null : () => setState(() { ratio = null; zoom = 1; x = y = .5; }), icon: const Icon(Icons.refresh), label: const Text('Restaurar recorte')),
          ]),
          if (busy) const LinearProgressIndicator(),
        ])),
  );
}

class _CropPreview extends CustomPainter {
  const _CropPreview(this.image, this.rect);
  final ui.Image image;
  final Rect rect;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawImageRect(image, rect, Offset.zero & size, Paint()..filterQuality = FilterQuality.high);
  @override
  bool shouldRepaint(_CropPreview oldDelegate) => oldDelegate.image != image || oldDelegate.rect != rect;
}
