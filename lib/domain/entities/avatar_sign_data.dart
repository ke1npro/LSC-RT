/// Punto tridimensional (normalizado 0.0 a 1.0)
class AvatarPoint {
  final double x;
  final double y;
  final double z;

  const AvatarPoint(this.x, this.y, [this.z = 0.0]);

  factory AvatarPoint.fromList(List<dynamic> list) {
    return AvatarPoint(
      (list[0] as num).toDouble(),
      (list[1] as num).toDouble(),
      list.length > 2 ? (list[2] as num).toDouble() : 0.0,
    );
  }

  Map<String, double> toMap() => {'x': x, 'y': y, 'z': z};
}

/// Ancla de cámara fija por seña para evitar zoom o bamboleo cuadro a cuadro.
class AvatarCameraAnchor {
  final double centerNormX;
  final double centerNormY;
  final double spanNormX;
  final double spanNormY;

  const AvatarCameraAnchor({
    required this.centerNormX,
    required this.centerNormY,
    required this.spanNormX,
    required this.spanNormY,
  });

  static const AvatarCameraAnchor fallback = AvatarCameraAnchor(
    centerNormX: 0.5,
    centerNormY: 0.42,
    spanNormX: 0.24,
    spanNormY: 0.0,
  );

  /// Calcula la mediana de centro y separación de hombros sobre todos los cuadros.
  factory AvatarCameraAnchor.fromFrames(List<AvatarFrame> frames) {
    if (frames.isEmpty) return fallback;
    final cxs = <double>[];
    final cys = <double>[];
    final sxs = <double>[];
    final sys = <double>[];

    for (final f in frames) {
      final ls = f.pose['left_shoulder'];
      final rs = f.pose['right_shoulder'];
      if (ls != null && rs != null) {
        cxs.add((ls.x + rs.x) * 0.5);
        cys.add((ls.y + rs.y) * 0.5);
        sxs.add((ls.x - rs.x).abs());
        sys.add((ls.y - rs.y).abs());
      }
    }

    if (cxs.isEmpty) return fallback;
    return AvatarCameraAnchor(
      centerNormX: _median(cxs),
      centerNormY: _median(cys),
      spanNormX: _median(sxs),
      spanNormY: _median(sys),
    );
  }

  /// Interpolación suave entre el encuadre de dos señas consecutivas.
  static AvatarCameraAnchor lerp(
    AvatarCameraAnchor a,
    AvatarCameraAnchor b,
    double t,
  ) {
    final s = t.clamp(0.0, 1.0);
    return AvatarCameraAnchor(
      centerNormX: a.centerNormX + (b.centerNormX - a.centerNormX) * s,
      centerNormY: a.centerNormY + (b.centerNormY - a.centerNormY) * s,
      spanNormX: a.spanNormX + (b.spanNormX - a.spanNormX) * s,
      spanNormY: a.spanNormY + (b.spanNormY - a.spanNormY) * s,
    );
  }

  static double _median(List<double> values) {
    values.sort();
    final mid = values.length ~/ 2;
    if (values.length.isOdd) return values[mid];
    return (values[mid - 1] + values[mid]) * 0.5;
  }
}

/// Cuadro cinemático individual de una seña (Pose corporal + Manos de 21 puntos)
class AvatarFrame {
  final Map<String, AvatarPoint> pose;
  final List<AvatarPoint>? leftHand;
  final List<AvatarPoint>? rightHand;
  final bool hasLeftHand;
  final bool hasRightHand;

  const AvatarFrame({
    required this.pose,
    this.leftHand,
    this.rightHand,
    required this.hasLeftHand,
    required this.hasRightHand,
  });

  /// Pose neutra de intérprete en reposo para pantallas sin animación activa.
  factory AvatarFrame.neutralRest({bool portrait = false}) {
    final spanHalf = portrait ? 0.16 : 0.11;
    final lsX = 0.5 + spanHalf;
    final rsX = 0.5 - spanHalf;
    const shoulderY = 0.40;

    final lwX = 0.5 + spanHalf * 0.48;
    final rwX = 0.5 - spanHalf * 0.48;
    const wristY = 0.74;

    final leftHandPts = _buildRelaxedHand(
      wristX: lwX,
      wristY: wristY,
      inwardSign: -1.0,
      scaleX: portrait ? 0.085 : 0.052,
      scaleY: 0.075,
    );
    final rightHandPts = _buildRelaxedHand(
      wristX: rwX,
      wristY: wristY,
      inwardSign: 1.0,
      scaleX: portrait ? 0.085 : 0.052,
      scaleY: 0.075,
    );

    return AvatarFrame(
      pose: {
        'nose': const AvatarPoint(0.5, 0.25),
        'left_shoulder': AvatarPoint(lsX, shoulderY),
        'right_shoulder': AvatarPoint(rsX, shoulderY),
        'left_elbow': AvatarPoint(lsX + spanHalf * 0.26, 0.62),
        'right_elbow': AvatarPoint(rsX - spanHalf * 0.26, 0.62),
        'left_wrist': AvatarPoint(lwX, wristY),
        'right_wrist': AvatarPoint(rwX, wristY),
      },
      leftHand: leftHandPts,
      rightHand: rightHandPts,
      hasLeftHand: true,
      hasRightHand: true,
    );
  }

  static List<AvatarPoint> _buildRelaxedHand({
    required double wristX,
    required double wristY,
    required double inwardSign,
    required double scaleX,
    required double scaleY,
  }) {
    // 21 landmarks anatómicos de una mano relajada apuntando levemente al centro.
    AvatarPoint pt(double dx, double dy) =>
        AvatarPoint(wristX + dx * inwardSign * scaleX, wristY + dy * scaleY);

    return [
      pt(0.00, 0.00), // 0: muñeca
      pt(0.22, -0.18), // 1..4: pulgar
      pt(0.45, -0.26),
      pt(0.66, -0.28),
      pt(0.82, -0.25),
      pt(0.38, 0.05), // 5..8: índice
      pt(0.68, 0.12),
      pt(0.88, 0.18),
      pt(1.02, 0.22),
      pt(0.36, 0.22), // 9..12: medio
      pt(0.68, 0.30),
      pt(0.90, 0.36),
      pt(1.04, 0.40),
      pt(0.32, 0.38), // 13..16: anular
      pt(0.62, 0.46),
      pt(0.82, 0.52),
      pt(0.95, 0.55),
      pt(0.26, 0.52), // 17..20: meñique
      pt(0.52, 0.60),
      pt(0.70, 0.64),
      pt(0.82, 0.67),
    ];
  }

  factory AvatarFrame.fromJson(Map<String, dynamic> json) {
    final poseMap = <String, AvatarPoint>{};
    final rawPose = json['pose'] ?? json['torso'];
    if (rawPose != null) {
      (rawPose as Map<String, dynamic>).forEach((k, v) {
        poseMap[k] = AvatarPoint.fromList(v as List<dynamic>);
      });
    }

    List<AvatarPoint>? lh;
    if (json['left_hand'] != null) {
      lh = (json['left_hand'] as List<dynamic>)
          .map((pt) => AvatarPoint.fromList(pt as List<dynamic>))
          .toList();
    }

    List<AvatarPoint>? rh;
    if (json['right_hand'] != null) {
      rh = (json['right_hand'] as List<dynamic>)
          .map((pt) => AvatarPoint.fromList(pt as List<dynamic>))
          .toList();
    }

    return AvatarFrame(
      pose: poseMap,
      leftHand: lh,
      rightHand: rh,
      hasLeftHand: json['has_left_hand'] ?? (lh != null && lh.isNotEmpty),
      hasRightHand: json['has_right_hand'] ?? (rh != null && rh.isNotEmpty),
    );
  }
}

/// Metadata pedagógica e instructiva de una seña
class PedagogicalMetadata {
  final String description;
  final String instructions;
  final String handshapeDescription;
  final String movementDescription;
  final String locationDescription;

  const PedagogicalMetadata({
    required this.description,
    required this.instructions,
    required this.handshapeDescription,
    required this.movementDescription,
    required this.locationDescription,
  });

  factory PedagogicalMetadata.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const PedagogicalMetadata(
        description: 'Seña canónica de Lengua de Señas Colombiana.',
        instructions: 'Imita la postura y movimiento del avatar.',
        handshapeDescription: 'Configuración estándar.',
        movementDescription: 'Movimiento fluido.',
        locationDescription: 'Espacio de articulación frontal.',
      );
    }
    return PedagogicalMetadata(
      description: json['description'] ?? 'Seña canónica de LSC.',
      instructions: json['instructions'] ?? 'Imita el movimiento del avatar.',
      handshapeDescription:
          json['handshape_description'] ?? 'Configuración estándar.',
      movementDescription:
          json['movement_description'] ?? 'Movimiento canónico.',
      locationDescription: json['location_description'] ?? 'Espacio frontal.',
    );
  }
}

/// Modelo completo de una seña canónica sintetizada para el Avatar
class AvatarSignData {
  final String id;
  final String signId;
  final String displayName;
  final String category;
  final String type; // UNIMANUAL o BIMANUAL
  final int totalFrames;
  final double fps;
  final double durationSeconds;
  final int apexFrame;
  final PedagogicalMetadata pedagogicalMetadata;
  final List<AvatarFrame> frames;
  final double? sourceAspect;
  final bool isFromDictionary;
  final bool isPreloaded;
  final String? videoAssetPath;
  final AvatarCameraAnchor cameraAnchor;

  AvatarSignData({
    required this.id,
    required this.signId,
    required this.displayName,
    required this.category,
    required this.type,
    required this.totalFrames,
    required this.fps,
    required this.durationSeconds,
    required this.apexFrame,
    required this.pedagogicalMetadata,
    required this.frames,
    this.sourceAspect,
    this.isFromDictionary = false,
    this.isPreloaded = false,
    this.videoAssetPath,
    AvatarCameraAnchor? cameraAnchor,
  }) : cameraAnchor = cameraAnchor ?? AvatarCameraAnchor.fromFrames(frames);

  bool get isBimanual => type.toUpperCase() == 'BIMANUAL';

  factory AvatarSignData.fromJson(Map<String, dynamic> json) {
    final framesList = (json['frames'] as List<dynamic>?)
            ?.map((f) => AvatarFrame.fromJson(f as Map<String, dynamic>))
            .toList() ??
        [];

    return AvatarSignData(
      id: json['id'] ?? '',
      signId: json['sign_id'] ?? json['id'] ?? '',
      displayName: json['display_name'] ?? json['id'] ?? '',
      category: json['category'] ?? 'General',
      type: json['type'] ?? 'UNIMANUAL',
      totalFrames: json['total_frames'] ?? framesList.length,
      fps: (json['fps'] as num?)?.toDouble() ?? 24.0,
      durationSeconds: (json['duration_seconds'] as num?)?.toDouble() ?? 2.0,
      apexFrame: json['apex_frame'] ?? (framesList.length ~/ 2),
      pedagogicalMetadata: PedagogicalMetadata.fromJson(
        json['pedagogical_metadata'] as Map<String, dynamic>?,
      ),
      frames: framesList,
    );
  }
}
