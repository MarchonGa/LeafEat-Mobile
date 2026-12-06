import 'package:flutter/material.dart';
import 'package:leafeat_mobile/features/establishments/domain/models/dish.dart';

void openDishGallery(BuildContext context, List<DishImage> photos, int index) {
  if (photos.isEmpty) return;
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => _Gallery(photos: photos, initial: index),
  ));
}

class _Gallery extends StatefulWidget {
  const _Gallery({required this.photos, required this.initial});
  final List<DishImage> photos;
  final int initial;
  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> with SingleTickerProviderStateMixin {
  late int index = widget.initial.clamp(0, widget.photos.length - 1).toInt();
  late final PageController pages = PageController(initialPage: index);
  final transform = TransformationController();
  bool zoomed = false;
  Offset tapPosition = Offset.zero;
  late final AnimationController zoomAnimation;
  Animation<Matrix4>? zoomTween;
  @override
  void initState() {
    super.initState();
    transform.addListener(_changed);
    zoomAnimation = AnimationController(vsync: this, duration: const Duration(milliseconds: 240))
      ..addListener(() {
        final value = zoomTween?.value;
        if (value != null) transform.value = value;
      });
  }

  void _changed() {
    final next = transform.value.getMaxScaleOnAxis() > 1.01;
    if (next != zoomed) setState(() => zoomed = next);
  }

  void _doubleTap() {
    zoomAnimation.stop();
    final target = zoomed ? Matrix4.identity() : Matrix4.diagonal3Values(2, 2, 1);
    if (!zoomed) {
      target.setTranslationRaw(-tapPosition.dx, -tapPosition.dy, 0);
    }
    zoomTween = Matrix4Tween(begin: transform.value.clone(), end: target)
        .animate(CurvedAnimation(parent: zoomAnimation, curve: Curves.easeInOut));
    zoomAnimation.forward(from: 0);
  }

  @override
  void dispose() {
    zoomAnimation.dispose();
    pages.dispose();
    transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text('${index + 1}/${widget.photos.length}'),
    ),
    body: PageView.builder(
      controller: pages,
      physics: zoomed ? const NeverScrollableScrollPhysics() : null,
      itemCount: widget.photos.length,
      onPageChanged: (value) {
        zoomAnimation.stop();
        transform.value = Matrix4.identity();
        setState(() => index = value);
      },
      itemBuilder: (context, i) => GestureDetector(
        onDoubleTapDown: i != index ? null : (details) => tapPosition = details.localPosition,
        onDoubleTap: i != index ? null : _doubleTap,
        child: InteractiveViewer(
          transformationController: i == index ? transform : null,
          onInteractionStart: (_) => zoomAnimation.stop(),
          minScale: 1,
          maxScale: 4,
          child: Center(child: Image.network(
            widget.photos[i].url,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, color: Colors.white),
          )),
        ),
      ),
    ),
  );
}
