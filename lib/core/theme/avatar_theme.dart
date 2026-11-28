import 'package:flutter/material.dart';

/// Configuración estética del Avatar ilustrado de Lengua de Señas.
///
/// Para cambiar la apariencia del personaje basta con ajustar estos colores
/// (piel, ropa, cabello, escenario) o agregar un nuevo factory. El painter
/// solo lee estos campos sin acoplarse a la lógica cinemática.
class AvatarTheme {
  /// Identificador interno para menús de selección.
  final String id;

  /// Color de identidad de la mano izquierda (pulsera y estela).
  final Color leftHandColor;

  /// Color de identidad de la mano derecha (pulsera y estela).
  final Color rightHandColor;

  /// Piel (iluminada) y su sombra (cuello, orejas, palma interior).
  final Color skinColor;
  final Color skinShadeColor;

  /// Ropa del torso, sombra de mangas y ribete del cuello.
  final Color shirtColor;
  final Color shirtShadeColor;
  final Color collarColor;

  /// Cabello y cejas.
  final Color hairColor;

  /// Contorno de tinta del personaje.
  final Color outlineColor;

  /// Escenario de estudio (gradiente superior, inferior, foco y luz de contorno).
  final Color stageTopColor;
  final Color stageBottomColor;
  final Color backdropColor;
  final Color rimLightColor;

  // Campos heredados conservados por compatibilidad con código externo.
  final Color torsoColor;
  final Color leftArmColor;
  final Color rightArmColor;
  final Color headColor;
  final Color jointColor;
  final Color trailColor;
  final double jointRadius;
  final double boneWidth;

  final bool showTrail;
  final int trailLength;
  final double glowSigma;

  /// Multiplicador del grosor del contorno.
  final double outlineScale;

  /// Dibuja el escenario de estudio y foco detrás del personaje.
  final bool showBackdrop;

  /// Relación de aspecto (ancho/alto) del video fuente del que se extrajeron
  /// las coordenadas normalizadas. Corrige proporciones del cuerpo.
  final double sourceAspect;

  const AvatarTheme({
    this.id = 'interpreter',
    this.leftHandColor = const Color(0xFFFFB020),
    this.rightHandColor = const Color(0xFF2EE5B5),
    this.skinColor = const Color(0xFFF3CBB0),
    this.skinShadeColor = const Color(0xFFD9A17C),
    this.shirtColor = const Color(0xFF1E293B),
    this.shirtShadeColor = const Color(0xFF0F172A),
    this.collarColor = const Color(0xFF334155),
    this.hairColor = const Color(0xFF241814),
    this.outlineColor = const Color(0xFF10182B),
    this.stageTopColor = const Color(0xFF16223D),
    this.stageBottomColor = const Color(0xFF090E1B),
    this.backdropColor = const Color(0xFF2C4878),
    this.rimLightColor = const Color(0xFF5CE1E6),
    this.torsoColor = const Color(0xFF1E293B),
    this.leftArmColor = const Color(0xFFFFB020),
    this.rightArmColor = const Color(0xFF2EE5B5),
    this.headColor = const Color(0xFFF3CBB0),
    this.jointColor = Colors.white,
    this.trailColor = const Color(0xFF00E5FF),
    this.jointRadius = 4.0,
    this.boneWidth = 3.5,
    this.showTrail = true,
    this.trailLength = 10,
    this.glowSigma = 8.0,
    this.outlineScale = 0.88,
    this.showBackdrop = true,
    this.sourceAspect = 16 / 9,
  });

  /// Preset Intérprete profesional en estudio (por defecto). Camiseta oscura
  /// para máximo contraste con las manos.
  factory AvatarTheme.interpreter() => const AvatarTheme();

  /// Se conserva el nombre `neon` apuntando al preset por defecto.
  factory AvatarTheme.neon() => const AvatarTheme();

  /// Preset Personaje con camiseta azul clásico.
  factory AvatarTheme.character() => const AvatarTheme(
        id: 'character',
        shirtColor: Color(0xFF3D6FE0),
        shirtShadeColor: Color(0xFF2547A8),
        collarColor: Color(0xFF5A89F2),
        backdropColor: Color(0xFF2A3E70),
      );

  /// Preset Didáctico de Alto Contraste (contorno marcado, fondo neutro).
  factory AvatarTheme.highContrast() => const AvatarTheme(
        id: 'high_contrast',
        shirtColor: Color(0xFF181B22),
        shirtShadeColor: Color(0xFF0D0F14),
        collarColor: Color(0xFF2F3542),
        hairColor: Color(0xFF111111),
        outlineColor: Color(0xFF05070D),
        stageTopColor: Color(0xFF1E2433),
        stageBottomColor: Color(0xFF0B0E17),
        backdropColor: Color(0xFF3A445C),
        leftHandColor: Color(0xFFFFA000),
        rightHandColor: Color(0xFF00D69F),
        glowSigma: 6.0,
        outlineScale: 1.35,
        trailLength: 8,
      );

  /// Preset Esmeralda (camiseta verde bosque y estudio esmeralda).
  factory AvatarTheme.emerald() => const AvatarTheme(
        id: 'emerald',
        shirtColor: Color(0xFF117A5B),
        shirtShadeColor: Color(0xFF0A4F3A),
        collarColor: Color(0xFF1CA37B),
        hairColor: Color(0xFF3A2318),
        skinColor: Color(0xFFD69C76),
        skinShadeColor: Color(0xFFB37A56),
        stageTopColor: Color(0xFF112925),
        stageBottomColor: Color(0xFF071412),
        backdropColor: Color(0xFF1E574B),
        rimLightColor: Color(0xFF4ADE80),
      );

  /// Crea una copia de este tema reemplazando los campos indicados.
  AvatarTheme copyWith({
    double? sourceAspect,
    bool? showTrail,
    bool? showBackdrop,
  }) {
    return AvatarTheme(
      id: id,
      leftHandColor: leftHandColor,
      rightHandColor: rightHandColor,
      skinColor: skinColor,
      skinShadeColor: skinShadeColor,
      shirtColor: shirtColor,
      shirtShadeColor: shirtShadeColor,
      collarColor: collarColor,
      hairColor: hairColor,
      outlineColor: outlineColor,
      stageTopColor: stageTopColor,
      stageBottomColor: stageBottomColor,
      backdropColor: backdropColor,
      rimLightColor: rimLightColor,
      torsoColor: torsoColor,
      leftArmColor: leftArmColor,
      rightArmColor: rightArmColor,
      headColor: headColor,
      jointColor: jointColor,
      trailColor: trailColor,
      jointRadius: jointRadius,
      boneWidth: boneWidth,
      showTrail: showTrail ?? this.showTrail,
      trailLength: trailLength,
      glowSigma: glowSigma,
      outlineScale: outlineScale,
      showBackdrop: showBackdrop ?? this.showBackdrop,
      sourceAspect: sourceAspect ?? this.sourceAspect,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AvatarTheme &&
          id == other.id &&
          sourceAspect == other.sourceAspect &&
          showTrail == other.showTrail &&
          showBackdrop == other.showBackdrop;

  @override
  int get hashCode => Object.hash(id, sourceAspect, showTrail, showBackdrop);
}
