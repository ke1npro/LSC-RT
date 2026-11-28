import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../../core/theme/avatar_theme.dart';
import '../../../domain/entities/avatar_sign_data.dart';

/// Painter del Avatar ilustrado de Lengua de Señas en escenario de estudio.
///
/// Renderiza un intérprete en encuadre de busto estable por seña sobre un
/// escenario con foco, horizonte, sombra de piso, luz de contorno, viñeta,
/// mirada reactiva hacia la mano activa y manos limpias con pulsera de color.
class AvatarPosePainter extends CustomPainter {
  final AvatarFrame? frame;
  final AvatarTheme theme;
  final bool isMirrored;
  final List<Offset> rightHandTrail;
  final List<Offset> leftHandTrail;
  final AvatarCameraAnchor? cameraAnchor;
  final int? fixedBlinkMs;

  AvatarPosePainter({
    required this.frame,
    this.theme = const AvatarTheme(),
    this.isMirrored = false,
    this.rightHandTrail = const [],
    this.leftHandTrail = const [],
    this.cameraAnchor,
    this.fixedBlinkMs,
  });

  static const List<List<int>> _fingerChains = [
    [17, 18, 19, 20], // Meñique
    [13, 14, 15, 16], // Anular
    [9, 10, 11, 12], // Medio
    [5, 6, 7, 8], // Índice
    [1, 2, 3, 4], // Pulgar
  ];
  static const List<int> _palmIdx = [0, 1, 5, 9, 13, 17];

  /// Conexiones de los 21 puntos de la mano (conservado por compatibilidad).
  static const List<List<int>> handConnections = [
    [0, 1], [1, 2], [2, 3], [3, 4],
    [0, 5], [5, 6], [6, 7], [7, 8],
    [9, 10], [10, 11], [11, 12],
    [13, 14], [14, 15], [15, 16],
    [0, 17], [17, 18], [18, 19], [19, 20],
    [5, 9], [9, 13], [13, 17],
  ];

  late Offset _anchorRaw;
  late Offset _anchorScreen;
  late double _k;
  late double _s; // Unidad corporal: ancho de hombros en pixeles.

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final f = frame ??
        AvatarFrame.neutralRest(portrait: theme.sourceAspect < 1.0);

    _setupCamera(f, size);
    final ow = math.max(1.2, _s * 0.017 * theme.outlineScale);

    if (theme.showBackdrop) {
      _drawStageBackground(canvas, size);
    }

    final ls = _map(f.pose['left_shoulder']);
    final rs = _map(f.pose['right_shoulder']);
    final shoulderL = ls ?? _anchorScreen + Offset(_s / 2, 0);
    final shoulderR = rs ?? _anchorScreen - Offset(_s / 2, 0);

    var dir = shoulderL - shoulderR;
    final len = dir.distance;
    dir = len > 0 ? dir / len : const Offset(1, 0);
    var down = Offset(-dir.dy, dir.dx);
    if (down.dy < 0) down = -down;
    final mid = (shoulderL + shoulderR) / 2;

    final nose = _map(f.pose['nose']);
    var headVec = nose != null ? nose - mid : -down;
    if (headVec.distance < 1e-3) headVec = -down;
    final headCenter = mid + headVec / headVec.distance * (_s * 0.58);

    final lHand = _handOffsets(f.hasLeftHand ? f.leftHand : null);
    final rHand = _handOffsets(f.hasRightHand ? f.rightHand : null);
    final lEnd = lHand?.first ?? _map(f.pose['left_wrist']);
    final rEnd = rHand?.first ?? _map(f.pose['right_wrist']);

    // Foco de atención para la mirada reactiva (mano activa más elevada).
    final gazeTarget = _selectGazeTarget(lHand, rHand, lEnd, rEnd);

    _drawFloorPresence(canvas, size, mid);
    _drawNeck(canvas, mid, headCenter, ow);
    _drawTorsoBust(canvas, size, shoulderL, shoulderR, mid, dir, down, ow);
    _drawHead(canvas, headCenter, mid, ow, gazeTarget);

    final lz = f.pose['left_wrist']?.z ?? 0;
    final rz = f.pose['right_wrist']?.z ?? 0;
    final arms = <_ArmSpec>[
      _ArmSpec(shoulderL, _map(f.pose['left_elbow']), lEnd, lHand,
          theme.leftHandColor, lz, leftHandTrail),
      _ArmSpec(shoulderR, _map(f.pose['right_elbow']), rEnd, rHand,
          theme.rightHandColor, rz, rightHandTrail),
    ]..sort((a, b) => b.z.compareTo(a.z));

    for (final arm in arms) {
      if (theme.showTrail) _drawTrail(canvas, arm.trail, arm.color);
      _drawArm(canvas, arm.shoulder, arm.elbow, arm.end, arm.color, ow);
      if (arm.hand != null) _drawHand(canvas, arm.hand!, arm.color, ow);
    }

    if (theme.showBackdrop) {
      _drawStudioVignette(canvas, size);
    }
  }

  Offset? _selectGazeTarget(
    List<Offset>? lHand,
    List<Offset>? rHand,
    Offset? lEnd,
    Offset? rEnd,
  ) {
    final lPt = lHand != null && lHand.length > 9 ? lHand[9] : lEnd;
    final rPt = rHand != null && rHand.length > 9 ? rHand[9] : rEnd;
    if (lPt != null && rPt != null) {
      return lPt.dy <= rPt.dy ? lPt : rPt;
    }
    return rPt ?? lPt;
  }

  // ---------------------------------------------------------------------------
  // Encuadre estable por seña
  // ---------------------------------------------------------------------------

  Offset _raw(double x, double y) =>
      Offset((isMirrored ? 1.0 - x : x) * theme.sourceAspect, y);

  void _setupCamera(AvatarFrame f, Size size) {
    double sRaw;
    final anchor = cameraAnchor;
    if (anchor != null) {
      _anchorRaw = _raw(anchor.centerNormX, anchor.centerNormY);
      final dx = anchor.spanNormX * theme.sourceAspect;
      final dy = anchor.spanNormY;
      sRaw = math.max(math.sqrt(dx * dx + dy * dy), 0.10);
    } else {
      final ls = f.pose['left_shoulder'];
      final rs = f.pose['right_shoulder'];
      if (ls != null && rs != null) {
        final a = _raw(ls.x, ls.y);
        final b = _raw(rs.x, rs.y);
        _anchorRaw = (a + b) / 2;
        sRaw = math.max((a - b).distance, 0.10);
      } else {
        _anchorRaw = _raw(0.5, 0.42);
        sRaw = 0.18;
      }
    }
    _s = math.min(size.width * 0.37, size.height * 0.31);
    _k = _s / sRaw;
    _anchorScreen = Offset(size.width / 2, size.height * 0.47);
  }

  Offset? _map(AvatarPoint? p) {
    if (p == null) return null;
    return _anchorScreen + (_raw(p.x, p.y) - _anchorRaw) * _k;
  }

  List<Offset>? _handOffsets(List<AvatarPoint>? pts) {
    if (pts == null || pts.length < 21) return null;
    return pts.map((p) => _map(p)!).toList();
  }

  // ---------------------------------------------------------------------------
  // Escenario de estudio (fondo, foco, piso y viñeta)
  // ---------------------------------------------------------------------------

  void _drawStageBackground(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(size.width * 0.5, 0),
          Offset(size.width * 0.5, size.height),
          [theme.stageTopColor, theme.stageBottomColor],
        ),
    );

    // Foco cenital detrás del intérprete.
    final spotCenter = Offset(size.width * 0.5, size.height * 0.38);
    final spotRadius = math.max(size.width, size.height) * 0.58;
    canvas.drawCircle(
      spotCenter,
      spotRadius,
      Paint()
        ..shader = ui.Gradient.radial(
          spotCenter,
          spotRadius,
          [
            theme.backdropColor.withValues(alpha: 0.52),
            theme.backdropColor.withValues(alpha: 0.16),
            theme.backdropColor.withValues(alpha: 0.0),
          ],
          const [0.0, 0.55, 1.0],
        ),
    );

    // Línea de horizonte tenue de estudio.
    final horizonY = size.height * 0.78;
    canvas.drawLine(
      Offset(size.width * 0.08, horizonY),
      Offset(size.width * 0.92, horizonY),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(size.width * 0.08, horizonY),
          Offset(size.width * 0.92, horizonY),
          [
            theme.rimLightColor.withValues(alpha: 0.0),
            theme.rimLightColor.withValues(alpha: 0.16),
            theme.rimLightColor.withValues(alpha: 0.0),
          ],
          const [0.0, 0.5, 1.0],
        )
        ..strokeWidth = 1.0,
    );
  }

  void _drawFloorPresence(Canvas canvas, Size size, Offset mid) {
    final shadowCenter = Offset(mid.dx, size.height * 0.93);
    final shadowRect = Rect.fromCenter(
      center: shadowCenter,
      width: _s * 2.1,
      height: _s * 0.42,
    );
    canvas.drawOval(
      shadowRect,
      Paint()
        ..shader = ui.Gradient.radial(
          shadowCenter,
          _s * 1.05,
          [
            Colors.black.withValues(alpha: 0.48),
            Colors.black.withValues(alpha: 0.0),
          ],
        ),
    );
  }

  void _drawStudioVignette(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.45);
    final radius = math.max(size.width, size.height) * 0.78;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          radius,
          [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.14),
            Colors.black.withValues(alpha: 0.46),
          ],
          const [0.52, 0.80, 1.0],
        ),
    );
  }

  // ---------------------------------------------------------------------------
  // Cuerpo (encuadre de busto profesional)
  // ---------------------------------------------------------------------------

  void _drawNeck(Canvas canvas, Offset mid, Offset head, double ow) {
    final w = _s * 0.23;
    final top = head + (mid - head) * 0.34;
    canvas.drawLine(
      top,
      mid,
      Paint()
        ..color = theme.outlineColor
        ..strokeWidth = w + ow * 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      top,
      mid,
      Paint()
        ..color = theme.skinShadeColor
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawTorsoBust(
    Canvas canvas,
    Size size,
    Offset ls,
    Offset rs,
    Offset mid,
    Offset dir,
    Offset down,
    double ow,
  ) {
    final s = _s;
    final lt = ls + dir * (s * 0.10);
    final rt = rs - dir * (s * 0.10);
    final bottomDistance = math.max(s * 1.95, (size.height - mid.dy) + ow * 4);
    final hemCenter = mid + down * bottomDistance;
    final hemL = hemCenter + dir * (s * 0.62);
    final hemR = hemCenter - dir * (s * 0.62);
    final neckL = mid + dir * (s * 0.18) - down * (s * 0.03);
    final neckR = mid - dir * (s * 0.18) - down * (s * 0.03);
    final collarDip = mid + down * (s * 0.17);

    final path = Path()
      ..moveTo(neckL.dx, neckL.dy)
      ..quadraticBezierTo(
        (ls - down * (s * 0.07)).dx,
        (ls - down * (s * 0.07)).dy,
        (lt + down * (s * 0.16)).dx,
        (lt + down * (s * 0.16)).dy,
      )
      ..lineTo(hemL.dx, hemL.dy)
      ..lineTo(hemR.dx, hemR.dy)
      ..lineTo((rt + down * (s * 0.16)).dx, (rt + down * (s * 0.16)).dy)
      ..quadraticBezierTo(
        (rs - down * (s * 0.07)).dx,
        (rs - down * (s * 0.07)).dy,
        neckR.dx,
        neckR.dy,
      )
      ..quadraticBezierTo(collarDip.dx, collarDip.dy, neckL.dx, neckL.dy)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          mid - down * (s * 0.12),
          mid + down * (s * 1.65),
          [theme.shirtColor, theme.shirtShadeColor],
        ),
    );

    // Ribete redondeado del cuello.
    final collarBand = Path()
      ..moveTo(neckR.dx, neckR.dy)
      ..quadraticBezierTo(collarDip.dx, collarDip.dy, neckL.dx, neckL.dy);
    canvas.drawPath(
      collarBand,
      Paint()
        ..color = theme.collarColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = ow * 3.0
        ..strokeCap = StrokeCap.round,
    );

    // Costuras sutiles de hombros.
    final seamPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = ow * 0.9
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      ls - dir * (s * 0.04),
      ls + down * (s * 0.26) - dir * (s * 0.02),
      seamPaint,
    );
    canvas.drawLine(
      rs + dir * (s * 0.04),
      rs + down * (s * 0.26) + dir * (s * 0.02),
      seamPaint,
    );

    // Luz de contorno superior en ambos hombros (rim light).
    final rimPaint = Paint()
      ..color = theme.rimLightColor.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = ow * 1.35
      ..strokeCap = StrokeCap.round;
    final rimL = Path()
      ..moveTo(neckL.dx, neckL.dy)
      ..quadraticBezierTo(
        (ls - down * (s * 0.075)).dx,
        (ls - down * (s * 0.075)).dy,
        lt.dx,
        (lt + down * (s * 0.08)).dy,
      );
    final rimR = Path()
      ..moveTo(neckR.dx, neckR.dy)
      ..quadraticBezierTo(
        (rs - down * (s * 0.075)).dx,
        (rs - down * (s * 0.075)).dy,
        rt.dx,
        (rt + down * (s * 0.08)).dy,
      );
    canvas.drawPath(rimL, rimPaint);
    canvas.drawPath(rimR, rimPaint);

    // Contorno exterior del busto.
    canvas.drawPath(
      path,
      Paint()
        ..color = theme.outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = ow
        ..strokeJoin = StrokeJoin.round,
    );

    // Volumen sutil en el pecho.
    final shine = mid + down * (s * 0.46) + dir * (s * 0.10);
    canvas.drawCircle(
      shine,
      s * 0.38,
      Paint()
        ..shader = ui.Gradient.radial(shine, s * 0.38, [
          Colors.white.withValues(alpha: 0.08),
          Colors.white.withValues(alpha: 0.0),
        ]),
    );
  }

  void _drawHead(
    Canvas canvas,
    Offset c,
    Offset mid,
    double ow,
    Offset? gazeTarget,
  ) {
    final s = _s;
    final w = s * 0.605;
    final h = s * 0.735;

    final v = c - mid;
    final tilt = math.atan2(v.dx, -v.dy).clamp(-0.45, 0.45);

    // Vector de mirada reactiva hacia la mano activa en coordenadas locales.
    Offset gazeOffset = Offset.zero;
    if (gazeTarget != null) {
      final rawLook = gazeTarget - c;
      final dist = rawLook.distance;
      if (dist > 1.0) {
        final unit = rawLook / dist;
        final cosT = math.cos(-tilt);
        final sinT = math.sin(-tilt);
        final localDir = Offset(
          unit.dx * cosT - unit.dy * sinT,
          unit.dx * sinT + unit.dy * cosT,
        );
        gazeOffset = Offset(
          (localDir.dx * w * 0.022).clamp(-w * 0.024, w * 0.024),
          (localDir.dy * h * 0.018).clamp(-h * 0.014, h * 0.022),
        );
      }
    }

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(tilt);

    final outline = Paint()
      ..color = theme.outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = ow;

    // Cabello trasero con volumen y luz de contorno superior.
    final hairBack = Rect.fromCenter(
      center: Offset(0, -h * 0.07),
      width: w * 1.14,
      height: h * 1.04,
    );
    canvas.drawOval(hairBack, Paint()..color = theme.hairColor);
    canvas.drawArc(
      hairBack.inflate(ow * 0.5),
      -math.pi * 0.85,
      math.pi * 0.70,
      false,
      Paint()
        ..color = theme.rimLightColor.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = ow * 1.3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(hairBack, outline);

    // Orejas.
    for (final sx in [-1.0, 1.0]) {
      final ear = Rect.fromCenter(
        center: Offset(sx * w * 0.50, h * 0.04),
        width: w * 0.15,
        height: h * 0.21,
      );
      canvas.drawOval(ear, Paint()..color = theme.skinShadeColor);
      canvas.drawOval(ear, outline);
    }

    // Rostro con iluminación suave superior izquierda.
    final face = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    canvas.drawOval(
      face,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(-w * 0.14, -h * 0.14),
          w * 0.84,
          [theme.skinColor, theme.skinShadeColor],
        ),
    );

    // Cabello frontal envolvente desde la coronilla (sin rendijas de piel arriba).
    final fringe = Path()
      ..moveTo(-w * 0.50, -h * 0.05)
      ..cubicTo(-w * 0.52, -h * 0.44, -w * 0.24, -h * 0.54, 0, -h * 0.54)
      ..cubicTo(w * 0.24, -h * 0.54, w * 0.52, -h * 0.44, w * 0.50, -h * 0.06)
      ..quadraticBezierTo(w * 0.30, -h * 0.30, w * 0.05, -h * 0.22)
      ..quadraticBezierTo(-w * 0.16, -h * 0.34, -w * 0.30, -h * 0.18)
      ..quadraticBezierTo(-w * 0.41, -h * 0.26, -w * 0.50, -h * 0.05)
      ..close();
    canvas.drawPath(fringe, Paint()..color = theme.hairColor);

    final hairShine = Path()
      ..moveTo(-w * 0.27, -h * 0.36)
      ..quadraticBezierTo(-w * 0.03, -h * 0.45, w * 0.22, -h * 0.35);
    canvas.drawPath(
      hairShine,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = ow * 1.6
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawOval(face, outline);

    // Ojos con iris, doble reflejo y mirada reactiva.
    final ms = (fixedBlinkMs ?? DateTime.now().millisecondsSinceEpoch) % 4200;
    final blink = ms < 130 ? 0.12 : 1.0;
    final eyeR = w * 0.066;

    for (final sx in [-1.0, 1.0]) {
      final ec = Offset(sx * w * 0.205, h * 0.025);
      final scleraRect = Rect.fromCenter(
        center: ec,
        width: eyeR * 2.35,
        height: eyeR * 2.45 * blink,
      );
      canvas.drawOval(
        scleraRect,
        Paint()..color = Colors.white.withValues(alpha: 0.92),
      );

      final irisCenter = ec + Offset(gazeOffset.dx, gazeOffset.dy * blink);
      canvas.drawOval(
        Rect.fromCenter(
          center: irisCenter,
          width: eyeR * 1.75,
          height: eyeR * 2.05 * blink,
        ),
        Paint()..color = const Color(0xFF2B211E),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: irisCenter,
          width: eyeR * 1.05,
          height: eyeR * 1.25 * blink,
        ),
        Paint()..color = theme.outlineColor,
      );

      if (blink > 0.5) {
        canvas.drawCircle(
          irisCenter + Offset(eyeR * 0.36, -eyeR * 0.44),
          eyeR * 0.34,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          irisCenter + Offset(-eyeR * 0.26, eyeR * 0.30),
          eyeR * 0.17,
          Paint()..color = Colors.white.withValues(alpha: 0.85),
        );
      }

      // Línea superior de pestañas.
      canvas.drawArc(
        scleraRect,
        -math.pi * 0.92,
        math.pi * 0.84,
        false,
        Paint()
          ..color = theme.outlineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = ow * 1.15
          ..strokeCap = StrokeCap.round,
      );

      // Ceja suave.
      final brow = Path()
        ..moveTo(ec.dx - eyeR * 1.45, ec.dy - eyeR * 2.05)
        ..quadraticBezierTo(
          ec.dx,
          ec.dy - eyeR * 2.85,
          ec.dx + eyeR * 1.45,
          ec.dy - eyeR * 2.10,
        );
      canvas.drawPath(
        brow,
        Paint()
          ..color = theme.hairColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = ow * 1.35
          ..strokeCap = StrokeCap.round,
      );

      // Rubor sutil.
      canvas.drawCircle(
        Offset(sx * w * 0.28, h * 0.17),
        w * 0.075,
        Paint()..color = const Color(0xFFFF7A7A).withValues(alpha: 0.18),
      );
    }

    // Nariz minimalista.
    final nosePath = Path()
      ..moveTo(-w * 0.018, h * 0.08)
      ..quadraticBezierTo(-w * 0.032, h * 0.135, 0, h * 0.145);
    canvas.drawPath(
      nosePath,
      Paint()
        ..color = theme.skinShadeColor.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = ow * 1.05
        ..strokeCap = StrokeCap.round,
    );

    // Sonrisa serena.
    final mouth = Path()
      ..moveTo(-w * 0.105, h * 0.215)
      ..quadraticBezierTo(0, h * 0.285, w * 0.105, h * 0.215);
    canvas.drawPath(
      mouth,
      Paint()
        ..color = theme.outlineColor.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = ow * 1.25
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  void _drawArm(
    Canvas canvas,
    Offset shoulder,
    Offset? elbow,
    Offset? end,
    Color identity,
    double ow,
  ) {
    if (elbow == null) return;
    final sleeveW = _s * 0.182;
    final skinW = _s * 0.122;

    if (end != null) {
      final cuff = elbow + (end - elbow) * 0.80;

      // Antebrazo desnudo (cuff -> muñeca) dibujado debajo del puño de la manga.
      canvas.drawLine(
        cuff,
        end,
        Paint()
          ..color = theme.outlineColor
          ..strokeWidth = skinW + ow * 2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        cuff,
        end,
        Paint()
          ..color = theme.skinShadeColor
          ..strokeWidth = skinW
          ..strokeCap = StrokeCap.round,
      );

      // Manga continua (hombro -> codo -> puño) sin parches circulares en el codo.
      final sleevePath = Path()
        ..moveTo(shoulder.dx, shoulder.dy)
        ..lineTo(elbow.dx, elbow.dy)
        ..lineTo(cuff.dx, cuff.dy);
      canvas.drawPath(
        sleevePath,
        Paint()
          ..color = theme.outlineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = sleeveW + ow * 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        sleevePath,
        Paint()
          ..shader = ui.Gradient.linear(
            shoulder,
            cuff,
            [theme.shirtColor, theme.shirtShadeColor],
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = sleeveW
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Aro / pulsera fina de identidad en la muñeca (izquierda vs derecha).
      final wristBandPos = elbow + (end - elbow) * 0.90;
      final armDir = end - elbow;
      final armLen = armDir.distance;
      if (armLen > 1.0) {
        final perp = Offset(-armDir.dy / armLen, armDir.dx / armLen);
        final bandHalf = skinW * 0.56;
        final b1 = wristBandPos - perp * bandHalf;
        final b2 = wristBandPos + perp * bandHalf;
        canvas.drawLine(
          b1,
          b2,
          Paint()
            ..color = theme.outlineColor
            ..strokeWidth = ow * 3.0
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          b1,
          b2,
          Paint()
            ..color = identity
            ..strokeWidth = ow * 1.85
            ..strokeCap = StrokeCap.round,
        );
      }
    } else {
      canvas.drawLine(
        shoulder,
        elbow,
        Paint()
          ..color = theme.outlineColor
          ..strokeWidth = sleeveW + ow * 2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        shoulder,
        elbow,
        Paint()
          ..color = theme.shirtColor
          ..strokeWidth = sleeveW
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Manos limpias con volumen de palma y uñas naturales
  // ---------------------------------------------------------------------------

  void _drawHand(Canvas canvas, List<Offset> p, Color identity, double ow) {
    final palmLen = (p[0] - p[9]).distance;
    final fw = (palmLen * 0.31).clamp(_s * 0.025, _s * 0.074);
    final palmCenter = (p[0] + p[5] + p[17]) / 3;

    // Resplandor muy sutil detrás de la palma para separar mano sobre torso oscuro.
    if (theme.glowSigma > 0) {
      final glowRadius = math.max(palmLen * 1.15, _s * 0.14);
      canvas.drawCircle(
        palmCenter,
        glowRadius,
        Paint()
          ..shader = ui.Gradient.radial(
            palmCenter,
            glowRadius,
            [
              identity.withValues(alpha: 0.16),
              identity.withValues(alpha: 0.0),
            ],
          ),
      );
    }

    final palm = Path()..moveTo(p[_palmIdx[0]].dx, p[_palmIdx[0]].dy);
    for (final i in _palmIdx.skip(1)) {
      palm.lineTo(p[i].dx, p[i].dy);
    }
    palm.close();
    canvas.drawPath(
      palm,
      Paint()
        ..color = theme.outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = fw * 1.2 + ow * 2
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      palm,
      Paint()
        ..color = theme.skinColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = fw * 1.2
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(palm, Paint()..color = theme.skinColor);

    // Sombra suave en la cavidad de la palma y línea tenue de nudillos.
    final hollowRadius = math.max(palmLen * 0.55, fw * 1.2);
    canvas.drawCircle(
      palmCenter,
      hollowRadius,
      Paint()
        ..shader = ui.Gradient.radial(
          palmCenter,
          hollowRadius,
          [
            theme.skinShadeColor.withValues(alpha: 0.42),
            theme.skinShadeColor.withValues(alpha: 0.0),
          ],
        ),
    );

    final knuckleLine = Path()
      ..moveTo(p[5].dx, p[5].dy)
      ..quadraticBezierTo(p[9].dx, p[9].dy, p[13].dx, p[13].dy)
      ..lineTo(p[17].dx, p[17].dy);
    canvas.drawPath(
      knuckleLine,
      Paint()
        ..color = theme.skinShadeColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = ow * 0.95
        ..strokeCap = StrokeCap.round,
    );

    final nailColor = Color.lerp(theme.skinColor, Colors.white, 0.30)!;

    for (final chain in _fingerChains) {
      final path = Path()..moveTo(p[chain[0]].dx, p[chain[0]].dy);
      for (final i in chain.skip(1)) {
        path.lineTo(p[i].dx, p[i].dy);
      }
      final isThumb = chain.first == 1;
      final w = isThumb ? fw * 1.08 : fw;
      canvas.drawPath(
        path,
        Paint()
          ..color = theme.outlineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w + ow * 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = theme.skinColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawCircle(
        p[chain.last],
        w * 0.25,
        Paint()..color = nailColor,
      );
    }
  }

  void _drawTrail(Canvas canvas, List<Offset> trail, Color color) {
    if (trail.length < 2) return;
    final pts = trail.map((o) => _map(AvatarPoint(o.dx, o.dy))!).toList();
    for (int i = 0; i < pts.length - 1; i++) {
      final t = (i + 1) / pts.length;
      canvas.drawLine(
        pts[i],
        pts[i + 1],
        Paint()
          ..color = color.withValues(alpha: t * 0.42)
          ..strokeWidth = _s * 0.055 * t
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant AvatarPosePainter oldDelegate) {
    return oldDelegate.frame != frame ||
        oldDelegate.theme != theme ||
        oldDelegate.cameraAnchor != cameraAnchor ||
        oldDelegate.isMirrored != isMirrored ||
        oldDelegate.rightHandTrail.length != rightHandTrail.length ||
        oldDelegate.leftHandTrail.length != leftHandTrail.length;
  }
}

class _ArmSpec {
  final Offset shoulder;
  final Offset? elbow;
  final Offset? end;
  final List<Offset>? hand;
  final Color color;
  final double z;
  final List<Offset> trail;

  _ArmSpec(
    this.shoulder,
    this.elbow,
    this.end,
    this.hand,
    this.color,
    this.z,
    this.trail,
  );
}
