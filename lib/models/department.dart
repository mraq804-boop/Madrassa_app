import 'package:flutter/material.dart';

class Department {
  final String id;
  final String name;
  final String nameEn;
  final String description;
  final String iconCode;

  const Department({
    required this.id,
    required this.name,
    required this.nameEn,
    required this.description,
    required this.iconCode,
  });

  IconData get icon => _iconFromCode(iconCode);

  static IconData _iconFromCode(String code) {
    switch (code) {
      case 'book':
        return Icons.book;
      case 'menu_book':
        return Icons.menu_book;
      case 'translate':
        return Icons.translate;
      case 'school':
        return Icons.school;
      case 'card_membership':
        return Icons.card_membership;
      case 'auto_stories':
        return Icons.auto_stories;
      case 'menu':
        return Icons.menu;
      case 'category':
        return Icons.category;
      default:
        return Icons.school;
    }
  }

  static const List<String> iconCodes = [
    'book',
    'menu_book',
    'translate',
    'school',
    'card_membership',
    'auto_stories',
    'menu',
    'category',
  ];

  /// Five default departments shown by default (hardcoded).
  static const List<Department> defaultDepartments = [
    Department(
      id: 'default_1',
      name: 'ناظرة القرآن',
      nameEn: 'Nazra Quran',
      description: 'Basic Quran reading classes',
      iconCode: 'book',
    ),
    Department(
      id: 'default_2',
      name: 'حفظ القرآن',
      nameEn: 'Hifz Quran',
      description: 'Quran memorization program',
      iconCode: 'menu_book',
    ),
    Department(
      id: 'default_3',
      name: 'ترجمه و تفسیر کلاس',
      nameEn: 'Tafseer Class',
      description: 'Quran translation and interpretation',
      iconCode: 'translate',
    ),
    Department(
      id: 'default_4',
      name: 'درس نظامی',
      nameEn: 'Dars Nizami',
      description: 'Traditional Islamic education',
      iconCode: 'school',
    ),
    Department(
      id: 'default_5',
      name: 'ڈپلومہ کورسز',
      nameEn: 'Diploma Courses',
      description: 'Diploma level courses',
      iconCode: 'card_membership',
    ),
  ];

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'nameEn': nameEn,
      'description': description,
      'iconCode': iconCode,
    };
  }

  factory Department.fromMap(String id, Map<String, dynamic> map) {
    return Department(
      id: id,
      name: map['name'] ?? '',
      nameEn: map['nameEn'] ?? '',
      description: map['description'] ?? '',
      iconCode: map['iconCode'] ?? 'school',
    );
  }
}
