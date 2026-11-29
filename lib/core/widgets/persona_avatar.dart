import 'package:flutter/material.dart';

import '../../data/models/persona.dart';
import '../utils/persona_icons.dart';

/// Gradient pairs (light, deep) used for persona accents.
const List<List<Color>> personaAccents = [
  [Color(0xFFE8B4BC), Color(0xFFC98494)], // rose
  [Color(0xFFC9B8DC), Color(0xFF9C86B8)], // lavender
  [Color(0xFFF0C4AE), Color(0xFFD9967A)], // apricot
  [Color(0xFFB9D4C7), Color(0xFF7FA894)], // sage
  [Color(0xFFE5B0CC), Color(0xFFBE7597)], // orchid
  [Color(0xFFB9C7E3), Color(0xFF8397BF)], // periwinkle
];

class PersonaAvatar extends StatelessWidget {
  const PersonaAvatar({super.key, required this.persona, this.size = 48});

  final Persona persona;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = personaAccents[persona.accent % personaAccents.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Icon(iconFor(persona.iconKey), size: size * 0.48, color: Colors.white),
    );
  }
}
