import '../entities/avatar_sign_data.dart';
import '../entities/face_bounds.dart';
import '../entities/hand_pose.dart';
import '../entities/landmark_point.dart';
import '../entities/recorded_sign.dart';
import '../usecases/resolve_body_pose_usecase.dart';

/// Convierte fotogramas de señas grabadas ([SignFrameLandmarks]) en [AvatarFrame]
/// para renderizarlos con el personaje ilustrado [AvatarPosePainter] sin deformación.
class SignFrameAvatarAdapter {
  static const double canonicalWidth = 360.0;
  static const double canonicalHeight = 640.0;
  static const double portraitSourceAspect = canonicalWidth / canonicalHeight;
  static const double landscapeSourceAspect = 16.0 / 9.0;
  static const double landscapeWidth = 640.0;
  static const double landscapeHeight = 360.0;

  static const FaceBounds _syntheticFace = FaceBounds(
    left: 0.38,
    top: 0.17,
    width: 0.24,
    height: 0.16,
  );

  static const FaceBounds _syntheticLandscapeFace = FaceBounds(
    left: 0.42,
    top: 0.16,
    width: 0.16,
    height: 0.18,
  );

  /// Convierte una seña grabada del diccionario ([RecordedSign]) en [AvatarSignData].
  static AvatarSignData toAvatarSignData(
    RecordedSign sign,
    ResolveBodyPoseUseCase poseUseCase,
  ) {
    final effectiveAspect = sign.sourceAspect ??
        (sign.isPreloaded ? landscapeSourceAspect : portraitSourceAspect);
    final isLandscape = effectiveAspect >= 1.0;

    poseUseCase.reset();
    final avatarFrames = sign.frames
        .map(
          (frame) => toAvatarFrame(
            frame,
            poseUseCase,
            isLandscape: isLandscape,
          ),
        )
        .toList(growable: false);

    return AvatarSignData(
      id: sign.id,
      signId: sign.id,
      displayName: sign.word,
      category: sign.category,
      type: sign.isBimanual ? 'BIMANUAL' : 'UNIMANUAL',
      totalFrames: avatarFrames.length,
      fps: sign.fps > 0 ? sign.fps : 20.0,
      durationSeconds: sign.durationMs / 1000.0,
      apexFrame: avatarFrames.isEmpty ? 0 : avatarFrames.length ~/ 2,
      pedagogicalMetadata: PedagogicalMetadata(
        description: sign.isPreloaded
            ? 'Seña precargada de Lengua de Señas Colombiana.'
            : 'Seña grabada en tu diccionario personal.',
        instructions: 'Imita la postura y el movimiento mostrado.',
        handshapeDescription: 'Configuración capturada.',
        movementDescription: 'Movimiento grabado.',
        locationDescription: 'Espacio frontal.',
      ),
      frames: avatarFrames,
      sourceAspect: effectiveAspect,
      isFromDictionary: true,
      isPreloaded: sign.isPreloaded,
      videoAssetPath: sign.videoAssetPath,
    );
  }

  /// Construye un [AvatarFrame] a partir de [frame] usando [poseUseCase].
  static AvatarFrame toAvatarFrame(
    SignFrameLandmarks frame,
    ResolveBodyPoseUseCase poseUseCase, {
    bool isLandscape = false,
  }) {
    final logicalW = isLandscape ? landscapeWidth : canonicalWidth;
    final logicalH = isLandscape ? landscapeHeight : canonicalHeight;
    final face = isLandscape ? _syntheticLandscapeFace : _syntheticFace;

    final pose = poseUseCase.execute(
      hands: frame.hands,
      faces: [face],
      logicalWidth: logicalW,
      logicalHeight: logicalH,
    );

    final Map<String, AvatarPoint> torso = {
      'nose': AvatarPoint(face.centerX, face.centerY),
      'left_shoulder': isLandscape
          ? const AvatarPoint(0.61, 0.37)
          : const AvatarPoint(0.66, 0.365),
      'right_shoulder': isLandscape
          ? const AvatarPoint(0.39, 0.37)
          : const AvatarPoint(0.34, 0.365),
    };

    for (final arm in pose.arms) {
      // En pantalla (espejo frente al usuario), x > 0.5 corresponde al lado
      // izquierdo del personaje (shoulderL) y x < 0.5 al lado derecho (shoulderR).
      final prefix = arm.isRightArm ? 'left' : 'right';
      torso['${prefix}_shoulder'] =
          _logicalToNormalized(arm.shoulder, logicalW, logicalH);
      torso['${prefix}_elbow'] =
          _logicalToNormalized(arm.elbow, logicalW, logicalH);
      torso['${prefix}_wrist'] =
          _logicalToNormalized(arm.wrist, logicalW, logicalH);
    }

    List<AvatarPoint>? leftHandPts;
    List<AvatarPoint>? rightHandPts;

    final validHands = frame.hands.where((h) => h.isValid).toList();
    if (validHands.length == 1) {
      final h = validHands.first;
      final isScreenRight = _isScreenRightHand(h);
      if (isScreenRight) {
        leftHandPts = _convertHand(h);
      } else {
        rightHandPts = _convertHand(h);
      }
    } else if (validHands.length >= 2) {
      final sorted = [...validHands.take(2)]
        ..sort((a, b) => a.wrist.x.compareTo(b.wrist.x));
      rightHandPts = _convertHand(sorted[0]);
      leftHandPts = _convertHand(sorted[1]);
    }

    return AvatarFrame(
      pose: torso,
      leftHand: leftHandPts,
      rightHand: rightHandPts,
      hasLeftHand: leftHandPts != null,
      hasRightHand: rightHandPts != null,
    );
  }

  static bool _isScreenRightHand(HandPose hand) {
    if (hand.wrist.x >= 0.5) return true;
    return false;
  }

  static AvatarPoint _logicalToNormalized(
    LandmarkPoint p,
    double logicalW,
    double logicalH,
  ) {
    return AvatarPoint(
      (p.x / logicalW) + 0.5,
      (p.y / logicalH) + 0.5,
      p.z,
    );
  }

  static List<AvatarPoint> _convertHand(HandPose hand) {
    return hand.landmarks
        .take(21)
        .map((pt) => AvatarPoint(pt.x, pt.y, pt.z))
        .toList();
  }
}
