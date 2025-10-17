import 'package:flutter/material.dart';

class Folder {
  String id;
  String name;
  Color color;
  String? parentId;

  Folder({
    required this.id,
    required this.name,
    required this.color,
    this.parentId,
  });

  Folder copyWith({
    String? id,
    String? name,
    Color? color,
    String? parentId,
  }) {
    return Folder(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      parentId: parentId ?? this.parentId,
    );
  }

  factory Folder.fromJson(Map<String, dynamic> json) {
    return Folder(
      id: json['id'],
      name: json['name'],
      color: Color(json['color']),
      parentId: json['parentId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'color': color.value,
      'parentId': parentId,
    };
  }
}
