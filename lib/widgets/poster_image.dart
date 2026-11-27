import 'dart:io';

import 'package:flutter/material.dart';


class PosterImage extends StatelessWidget {
  final String? path;
  final double width;
  final double height;
  final double radius;

  const PosterImage({
    super.key,
    required this.path,
    required this.width,
    required this.height,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = path != null && File(path!).existsSync();
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: hasFile
          ? Image.file(File(path!), width: width, height: height, fit: BoxFit.cover)
          : Container(
              width: width,
              height: height,
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Icon(Icons.movie_outlined, size: width * 0.45, color: Colors.white38),
            ),
    );
  }
}
