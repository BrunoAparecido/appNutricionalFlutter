import 'dart:io';
import 'package:flutter/material.dart';

/// Widget para exibir imagens salvas localmente ou ícones padrão
class CachedImageWidget extends StatelessWidget {
  final String? imagePath;
  final double size;
  final IconData defaultIcon;
  final BoxFit fit;
  final bool isCircular;

  const CachedImageWidget({
    super.key,
    this.imagePath,
    this.size = 50,
    this.defaultIcon = Icons.person,
    this.fit = BoxFit.cover,
    this.isCircular = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget imageWidget;

    if (imagePath != null && imagePath!.isNotEmpty) {
      final file = File(imagePath!);
      
      if (file.existsSync()) {
        imageWidget = Image.file(
          file,
          fit: fit,
          errorBuilder: (context, error, stackTrace) {
            return _buildDefaultIcon();
          },
        );
      } else {
        imageWidget = _buildDefaultIcon();
      }
    } else {
      imageWidget = _buildDefaultIcon();
    }

    if (isCircular) {
      return ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: imageWidget,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: size,
        height: size,
        child: imageWidget,
      ),
    );
  }

  Widget _buildDefaultIcon() {
    return Container(
      width: size,
      height: size,
      color: Colors.grey[300],
      child: Icon(
        defaultIcon,
        size: size * 0.6,
        color: Colors.grey[600],
      ),
    );
  }
}

// Exemplo de uso em uma ListTile:
/*
ListTile(
  leading: CachedImageWidget(
    imagePath: user.photo,
    size: 50,
    isCircular: true,
    defaultIcon: Icons.person,
  ),
  title: Text(user.name),
)
*/

// Exemplo de uso para alimentos:
/*
Card(
  child: Column(
    children: [
      CachedImageWidget(
        imagePath: food.photo,
        size: 100,
        isCircular: false,
        defaultIcon: Icons.restaurant,
      ),
      Text(food.name),
    ],
  ),
)
*/