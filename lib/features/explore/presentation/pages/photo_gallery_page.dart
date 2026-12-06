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

class _GalleryState extends State<_Gallery> {
  late int index = widget.initial;
  late final PageController pages = PageController(initialPage: index);
  final transform = TransformationController();
  bool zoomed = false;
  @override
  void initState() {
    super.initState();
    transform.addListener(_changed);
  }

  void _changed() {
    final next = transform.value.getMaxScaleOnAxis() > 1.01;
    if (next != zoomed) setState(() => zoomed = next);
  }

  @override
  void dispose() {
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
        transform.value = Matrix4.identity();
        setState(() => index = value);
      },
      itemBuilder: (context, i) => GestureDetector(
        onDoubleTap: i != index ? null : () {
          transform.value = zoomed ? Matrix4.identity() : Matrix4.diagonal3Values(2, 2, 1);
        },
        child: InteractiveViewer(
          transformationController: i == index ? transform : null,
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
