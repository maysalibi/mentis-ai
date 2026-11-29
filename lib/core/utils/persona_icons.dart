import 'package:flutter/material.dart';

const Map<String, IconData> personaIcons = {
  'auto_awesome': Icons.auto_awesome,
  'spa': Icons.spa_outlined,
  'school': Icons.school_outlined,
  'edit': Icons.edit_note,
  'balance': Icons.balance,
  'timer': Icons.timer_outlined,
  'favorite': Icons.favorite_border,
  'lightbulb': Icons.lightbulb_outline,
  'psychology': Icons.psychology_outlined,
  'code': Icons.code,
  'translate': Icons.translate,
  'restaurant': Icons.restaurant_menu,
  'fitness': Icons.fitness_center,
  'travel': Icons.flight_takeoff,
  'book': Icons.menu_book_outlined,
  'music': Icons.music_note_outlined,
};

IconData iconFor(String key) => personaIcons[key] ?? Icons.auto_awesome;
