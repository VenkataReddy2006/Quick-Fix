import 'dart:convert';
import 'dart:io' as io;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class ImageUtils {
  static ImageProvider? getImage(String? path) {
    if (path == null || path.trim().isEmpty) return null;

    if (path.startsWith('data:image')) {
      try {
        final base64String = path.split(',').last;
        return MemoryImage(base64Decode(base64String));
      } catch (e) {
        debugPrint('Error decoding base64 image: $e');
        return null;
      }
    }

    if (path.startsWith('http')) {
      return NetworkImage(path);
    }

    if (path.startsWith('assets/')) {
      return AssetImage(path);
    }

    if (kIsWeb) {
      return NetworkImage(path);
    }

    try {
      final file = io.File(path);
      if (file.existsSync()) {
        return FileImage(file);
      }
    } catch (e) {
      debugPrint('Error loading file image: $e');
    }

    return null;
  }

  static Widget getServicePlaceholder(String category, {double size = 40}) {
    IconData icon;
    Color color;

    switch (category.toLowerCase()) {
      case 'ac repair':
        icon = Icons.ac_unit_rounded;
        color = Colors.blue;
        break;
      case 'electrician':
        icon = Icons.bolt_rounded;
        color = Colors.orange;
        break;
      case 'plumbing':
        icon = Icons.water_drop_rounded;
        color = Colors.lightBlue;
        break;
      case 'cleaning':
        icon = Icons.cleaning_services_rounded;
        color = Colors.green;
        break;
      case 'carpentry':
        icon = Icons.architecture_rounded;
        color = Colors.brown;
        break;
      case 'appliance':
        icon = Icons.kitchen_rounded;
        color = Colors.deepOrange;
        break;
      default:
        icon = Icons.construction_rounded;
        color = Colors.grey;
    }

    return Container(
      color: color.withOpacity(0.1),
      child: Center(
        child: Icon(icon, size: size, color: color),
      ),
    );
  }
}
