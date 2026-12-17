import 'package:flutter/material.dart';

import 'common.dart';

// ---------------------------------------------------------------------------
// Modelo de dibujo, lienzo y utilidades de recorte para el Teléfono dibujado
// ---------------------------------------------------------------------------

const double kCanvasAspect = 4 / 5; // ancho / alto del lienzo normal

class Stroke {
  final Color color;
  final double width; // relativo al ancho del lienzo
  final List<Offset> pts; // normalizados 0..1
  Stroke(this.color, this.width, this.pts);
}

class DrawingPainter extends CustomPainter {
  final List<Stroke> strokes;
  final bool background;
  DrawingPainter(this.strokes, {this.background = true});

  @override
  void paint(Canvas canvas, Size size) {
    if (background) canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    for (final s in strokes) {
      final paint = Paint()
        ..color = s.color
        ..strokeWidth = s.width * size.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (s.pts.length == 1) {
        canvas.drawCircle(Offset(s.pts[0].dx * size.width, s.pts[0].dy * size.height), paint.strokeWidth / 2,
            Paint()..color = s.color);
        continue;
      }
      final path = Path()..moveTo(s.pts[0].dx * size.width, s.pts[0].dy * size.height);
      for (var i = 1; i < s.pts.length; i++) {
        path.lineTo(s.pts[i].dx * size.width, s.pts[i].dy * size.height);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant DrawingPainter old) => true;
}

/// Dibujo de solo lectura con proporción fija.
class DrawingView extends StatelessWidget {
  final List<Stroke> strokes;
  final double aspect;
  const DrawingView(this.strokes, {super.key, this.aspect = kCanvasAspect});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: aspect,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: CustomPaint(painter: DrawingPainter(strokes), size: Size.infinite),
        ),
      );
}

/// Dibujo de ejemplo de la app (line art negro sobre blanco, cuadrado).
class ExampleImage extends StatelessWidget {
  final String id;
  final bool rounded;
  const ExampleImage(this.id, {super.key, this.rounded = true});

  @override
  Widget build(BuildContext context) {
    final img = Container(
      color: Colors.white,
      child: Image.asset('assets/drawings/$id.png', fit: BoxFit.fill, filterQuality: FilterQuality.medium),
    );
    return AspectRatio(
      aspectRatio: 1,
      child: rounded ? ClipRRect(borderRadius: BorderRadius.circular(14), child: img) : img,
    );
  }
}

class DrawingPad extends StatefulWidget {
  final List<Stroke> strokes;
  final double aspect;
  const DrawingPad({super.key, required this.strokes, this.aspect = kCanvasAspect});
  @override
  State<DrawingPad> createState() => _DrawingPadState();
}

class _DrawingPadState extends State<DrawingPad> {
  static const colors = [
    Colors.black,
    Color(0xFFE53935),
    Color(0xFF1E88E5),
    Color(0xFF43A047),
    Color(0xFFFDD835),
    Color(0xFF6D4C41),
  ];
  static const widths = [0.008, 0.018, 0.04];
  Color color = Colors.black;
  double width = 0.018;
  bool eraser = false;

  Offset _norm(Offset p, Size size) =>
      Offset((p.dx / size.width).clamp(0.0, 1.0), (p.dy / size.height).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Flexible(
        child: Center(
          child: AspectRatio(
            aspectRatio: widget.aspect,
            child: LayoutBuilder(builder: (c, box) {
              final size = Size(box.maxWidth, box.maxHeight);
              return ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: GestureDetector(
                  onPanStart: (d) => setState(() => widget.strokes.add(Stroke(
                      eraser ? Colors.white : color, eraser ? width * 2.2 : width, [_norm(d.localPosition, size)]))),
                  onPanUpdate: (d) {
                    if (widget.strokes.isEmpty) return;
                    setState(() => widget.strokes.last.pts.add(_norm(d.localPosition, size)));
                  },
                  child: CustomPaint(painter: DrawingPainter(widget.strokes), size: size),
                ),
              );
            }),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, runSpacing: 6,
          children: [
        for (final c in colors)
          GestureDetector(
            onTap: () => setState(() {
              color = c;
              eraser = false;
            }),
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(color: !eraser && color == c ? C.pink : Colors.white24, width: 3),
              ),
            ),
          ),
        const SizedBox(width: 6),
        for (final w in widths)
          GestureDetector(
            onTap: () => setState(() => width = w),
            child: Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: width == w ? C.pink : Colors.white24, width: 2),
              ),
              child: Container(
                  width: 4 + w * 300, height: 4 + w * 300, decoration: const BoxDecoration(color: C.text, shape: BoxShape.circle)),
            ),
          ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => setState(() => eraser = !eraser),
          icon: Icon(Icons.auto_fix_normal_rounded, color: eraser ? C.pink : C.text),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: widget.strokes.isEmpty ? null : () => setState(() => widget.strokes.removeLast()),
          icon: const Icon(Icons.undo_rounded),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: widget.strokes.isEmpty ? null : () => setState(() => widget.strokes.clear()),
          icon: const Icon(Icons.delete_sweep_rounded),
        ),
      ]),
    ]);
  }
}

/// Muestra solo la región [r] (normalizada 0..1) de un contenido que se pinta
/// a tamaño completo con [builder]. El tamaño de la caja lo da el padre.
class CropView extends StatelessWidget {
  final Rect r;
  final Widget Function(Size full) builder;
  const CropView({super.key, required this.r, required this.builder});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final full = Size(box.maxWidth / r.width, box.maxHeight / r.height);
      return ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: 0,
          minHeight: 0,
          maxWidth: full.width,
          maxHeight: full.height,
          child: Transform.translate(
            offset: Offset(-r.left * full.width, -r.top * full.height),
            child: SizedBox.fromSize(size: full, child: builder(full)),
          ),
        ),
      );
    });
  }
}

/// Aparece con un fundido y un pequeño desplazamiento hacia arriba.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration duration;
  const FadeSlideIn({super.key, required this.child, this.duration = const Duration(milliseconds: 700)});
  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: widget.duration)..forward();
  late final Animation<double> a = CurvedAnimation(parent: c, curve: Curves.easeOutCubic);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: a,
        builder: (ctx, child) => Opacity(
          opacity: a.value,
          child: Transform.translate(offset: Offset(0, 40 * (1 - a.value)), child: child),
        ),
        child: widget.child,
      );
}

/// Cuadrícula de filas x columnas para [n] trozos. Devuelve (filas, columnas).
/// Producto exacto lo más cuadrado posible; si es primo ≥ 5 o queda muy
/// alargado (proporción > 3), la cuadrícula casi cuadrada inmediatamente mayor.
(int, int) gridFor(int n) {
  if (n <= 1) return (1, 1);
  var bestR = 1;
  for (var r = 1; r * r <= n; r++) {
    if (n % r == 0) bestR = r;
  }
  final bestC = n ~/ bestR;
  final isPrimeBig = n >= 5 && bestR == 1;
  if (!isPrimeBig && bestC / bestR <= 3) return (bestR, bestC);
  var r = 1;
  while ((r + 1) * (r + 1) <= n) {
    r++;
  }
  final c = (n / r).ceil();
  return (r, c);
}
