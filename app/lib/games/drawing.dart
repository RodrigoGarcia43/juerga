import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'mode': 'Versión',
    'classic': 'Clásico',
    'replica': 'Réplica',
    'memory': 'De memoria',
    'classicDesc': 'Frase → dibujo → descripción → dibujo…',
    'replicaDesc': 'Solo dibujos: copias el anterior viéndolo',
    'memoryDesc': 'Solo dibujos: lo ves unos segundos y lo dibujas de memoria',
    'source': 'Frase inicial',
    'srcApp': 'La pone la app',
    'srcPlayer': 'La escribe el primero',
    'drawTime': 'Tiempo para dibujar',
    'peekTime': 'Tiempo para memorizar',
    'startChain': 'Empezar cadena',
    'writePhrase': 'Escribe una frase para dibujar (cuanto más absurda, mejor)',
    'drawThis': 'Dibuja esto',
    'copyThis': 'Copia este dibujo',
    'memorize': 'Memoriza este dibujo',
    'drawFromMemory': 'Ahora dibújalo de memoria',
    'describe': '¿Qué es esto? Descríbelo en una frase',
    'describeHint': 'Es un…',
    'send': 'Listo, pasar',
    'step': 'Paso {i} de {n}',
    'initialPhrase': 'Frase inicial',
    'drew': 'Dibujo de {name}',
    'described': '{name} describió:',
    'wrote': '{name} escribió:',
    'appPhrase': 'La app eligió:',
    'reveal': 'La revelación',
    'seeAll': 'Ver todo',
    'voteBest': 'Votar mejor aporte',
    'bestWho': '¿Quién hizo el mejor aporte?',
    'anotherChain': 'Otra cadena',
    'swipe': 'Desliza →',
    'timeLeft': '{n} s',
    'empty': '(no dibujó nada, cobarde)',
    'emptyText': '(no escribió nada)',
    'tapToSeeNext': 'Siguiente',
  },
  'en': {
    'mode': 'Version',
    'classic': 'Classic',
    'replica': 'Replica',
    'memory': 'From memory',
    'classicDesc': 'Phrase → drawing → description → drawing…',
    'replicaDesc': 'Drawings only: copy the previous one while seeing it',
    'memoryDesc': 'Drawings only: see it for a few seconds, then draw it from memory',
    'source': 'Starting phrase',
    'srcApp': 'App picks it',
    'srcPlayer': 'First player writes it',
    'drawTime': 'Time to draw',
    'peekTime': 'Time to memorize',
    'startChain': 'Start chain',
    'writePhrase': 'Write a phrase to draw (the more absurd the better)',
    'drawThis': 'Draw this',
    'copyThis': 'Copy this drawing',
    'memorize': 'Memorize this drawing',
    'drawFromMemory': 'Now draw it from memory',
    'describe': 'What is this? Describe it in one sentence',
    'describeHint': 'It\'s a…',
    'send': 'Done, pass it on',
    'step': 'Step {i} of {n}',
    'initialPhrase': 'Starting phrase',
    'drew': '{name}\'s drawing',
    'described': '{name} described:',
    'wrote': '{name} wrote:',
    'appPhrase': 'The app picked:',
    'reveal': 'The reveal',
    'seeAll': 'See all',
    'voteBest': 'Vote best contribution',
    'bestWho': 'Who made the best contribution?',
    'anotherChain': 'Another chain',
    'swipe': 'Swipe →',
    'timeLeft': '{n} s',
    'empty': '(drew nothing, coward)',
    'emptyText': '(wrote nothing)',
    'tapToSeeNext': 'Next',
  },
};

// ---------------------------------------------------------------------------
// Modelo de dibujo
// ---------------------------------------------------------------------------

const double kCanvasAspect = 4 / 5; // ancho / alto, igual en todas partes

class Stroke {
  final Color color;
  final double width; // relativo al ancho del lienzo
  final List<Offset> pts; // normalizados 0..1
  Stroke(this.color, this.width, this.pts);
}

class DrawingPainter extends CustomPainter {
  final List<Stroke> strokes;
  DrawingPainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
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

/// Dibujo de solo lectura, con la proporción fija.
class DrawingView extends StatelessWidget {
  final List<Stroke> strokes;
  const DrawingView(this.strokes, {super.key});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: kCanvasAspect,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: CustomPaint(painter: DrawingPainter(strokes), size: Size.infinite),
        ),
      );
}

class DrawingPad extends StatefulWidget {
  final List<Stroke> strokes;
  const DrawingPad({super.key, required this.strokes});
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
        child: AspectRatio(
          aspectRatio: kCanvasAspect,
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

// ---------------------------------------------------------------------------
// Juego
// ---------------------------------------------------------------------------

enum _Kind { prompt, drawing, description }

class _Step {
  final Player? author;
  final _Kind kind;
  final String? text;
  final List<Stroke>? strokes;
  _Step({this.author, required this.kind, this.text, this.strokes});
}

enum _Phase { config, pass, peek, work, reveal, all }

class DrawingGame extends StatefulWidget {
  const DrawingGame({super.key});
  @override
  State<DrawingGame> createState() => _DrawingGameState();
}

class _DrawingGameState extends State<DrawingGame> {
  static const id = 'drawing';
  final raw = <String, num>{};
  List<String>? prompts;

  String mode = 'classic';
  String source = 'app';
  int drawTime = 60;
  int peekTime = 5;

  _Phase phase = _Phase.config;
  List<Player> order = [];
  int turn = 0; // índice en order
  final steps = <_Step>[];

  // trabajo en curso
  List<Stroke> strokes = [];
  final textCtrl = TextEditingController();
  Timer? _timer;
  int secondsLeft = 0;
  final pageCtrl = PageController();
  int page = 0;

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AppState>().configFor(id);
    mode = cfg['mode'] ?? 'classic';
    source = cfg['source'] ?? 'app';
    drawTime = cfg['drawTime'] ?? 60;
    peekTime = cfg['peekTime'] ?? 5;
    Content.strings('drawing', 'prompts').then((p) {
      if (mounted) setState(() => prompts = p);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    textCtrl.dispose();
    pageCtrl.dispose();
    super.dispose();
  }

  void _saveCfg() => context
      .read<AppState>()
      .saveConfig(id, {'mode': mode, 'source': source, 'drawTime': drawTime, 'peekTime': peekTime});

  void _startChain() {
    _saveCfg();
    steps.clear();
    order = [...sessionPlayers(context)]..shuffle(rng);
    turn = 0;
    if (source == 'app') {
      final i = context.read<AppState>().draw(id, prompts!.length);
      steps.add(_Step(kind: _Kind.prompt, text: prompts![i]));
    }
    setState(() => phase = _Phase.pass);
  }

  Player get current => order[turn];

  /// Qué le toca hacer al jugador actual.
  _Kind get _task {
    if (steps.isEmpty) return _Kind.prompt; // el primero escribe la frase
    final prev = steps.last;
    if (mode != 'classic') return _Kind.drawing;
    return prev.kind == _Kind.drawing ? _Kind.description : _Kind.drawing;
  }

  void _beginTurn() {
    strokes = [];
    textCtrl.clear();
    if (_task == _Kind.drawing && mode == 'memory' && steps.last.kind == _Kind.drawing) {
      setState(() {
        phase = _Phase.peek;
        secondsLeft = peekTime;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        if (secondsLeft <= 1) {
          t.cancel();
          Sfx.play('go');
          _startWork();
        } else {
          setState(() => secondsLeft--);
        }
      });
    } else {
      _startWork();
    }
  }

  void _startWork() {
    setState(() => phase = _Phase.work);
    _timer?.cancel();
    if (_task == _Kind.drawing && drawTime > 0) {
      secondsLeft = drawTime;
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        if (secondsLeft <= 1) {
          t.cancel();
          Sfx.play('buzzer');
          _submit();
        } else {
          setState(() => secondsLeft--);
          if (secondsLeft <= 5) Sfx.play('tick');
        }
      });
    }
  }

  void _submit() {
    _timer?.cancel();
    final task = _task;
    if (task == _Kind.drawing) {
      steps.add(_Step(author: current, kind: _Kind.drawing, strokes: [...strokes]));
    } else {
      steps.add(_Step(author: current, kind: task, text: textCtrl.text.trim()));
    }
    FocusScope.of(context).unfocus();
    if (turn + 1 >= order.length) {
      Sfx.play('win');
      setState(() {
        phase = _Phase.reveal;
        page = 0;
      });
    } else {
      setState(() {
        turn++;
        phase = _Phase.pass;
      });
    }
  }

  // ---------------------------------------------------------------- vistas
  Widget _config() {
    if (prompts == null) return const LoadingView();
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Center(child: Text('🎨', style: TextStyle(fontSize: 80))),
      ChoiceRow<String>(
        label: trg(_s, 'mode'),
        options: const ['classic', 'replica', 'memory'],
        value: mode,
        labelOf: (o) => trg(_s, o),
        onChanged: (v) => setState(() => mode = v),
      ),
      Text(trg(_s, '${mode}Desc'), style: const TextStyle(color: C.muted)),
      ChoiceRow<String>(
        label: trg(_s, 'source'),
        options: const ['app', 'player'],
        value: source,
        labelOf: (o) => trg(_s, o == 'app' ? 'srcApp' : 'srcPlayer'),
        onChanged: (v) => setState(() => source = v),
      ),
      ChoiceRow<int>(
        label: trg(_s, 'drawTime'),
        options: const [0, 30, 60, 90],
        value: drawTime,
        labelOf: (o) => o == 0 ? tr('noLimit') : tr('seconds', {'n': o}),
        onChanged: (v) => setState(() => drawTime = v),
      ),
      if (mode == 'memory')
        ChoiceRow<int>(
          label: trg(_s, 'peekTime'),
          options: const [3, 5, 8],
          value: peekTime,
          labelOf: (o) => tr('seconds', {'n': o}),
          onChanged: (v) => setState(() => peekTime = v),
        ),
      const SizedBox(height: 20),
      FilledButton.icon(
          onPressed: _startChain, icon: const Icon(Icons.brush_rounded), label: Text(trg(_s, 'startChain'))),
    ]);
  }

  Widget _prevContent({double? maxHeight}) {
    final prev = steps.last;
    if (prev.kind == _Kind.drawing) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight ?? double.infinity),
        child: Center(child: DrawingView(prev.strokes!)),
      );
    }
    return BigCard(prev.text!.isEmpty ? trg(_s, 'emptyText') : prev.text!, fontSize: 24, color: C.surface2);
  }

  Widget _timerPill() => drawTime > 0
      ? Pill(trg(_s, 'timeLeft', {'n': secondsLeft}), color: secondsLeft <= 5 ? C.red : C.cyan)
      : const SizedBox();

  Widget _work() {
    final task = _task;
    final header = Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        AvatarImg(current.avatar, size: 34),
        const SizedBox(width: 8),
        Expanded(child: Text(playerName(current), style: display(18), overflow: TextOverflow.ellipsis)),
        Text(trg(_s, 'step', {'i': steps.length + 1, 'n': steps.length + order.length - turn}),
            style: const TextStyle(color: C.muted)),
        const SizedBox(width: 8),
        if (task == _Kind.drawing) _timerPill(),
      ]),
    );

    if (task == _Kind.prompt || task == _Kind.description) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        header,
        if (task == _Kind.description) ...[
          Text(trg(_s, 'describe'), style: display(20), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          _prevContent(maxHeight: 340),
        ] else
          Text(trg(_s, 'writePhrase'), style: display(20), textAlign: TextAlign.center),
        const SizedBox(height: 14),
        TextField(
          controller: textCtrl,
          autofocus: true,
          maxLength: 90,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: task == _Kind.description ? trg(_s, 'describeHint') : null),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () {
            if (textCtrl.text.trim().isEmpty && task == _Kind.prompt) return;
            _submit();
          },
          child: Text(trg(_s, 'send')),
        ),
      ]);
    }

    // Dibujar
    final prev = steps.last;
    Widget top;
    if (prev.kind != _Kind.drawing) {
      top = Column(children: [
        Text(trg(_s, 'drawThis'), style: const TextStyle(color: C.muted)),
        Text(prev.text!.isEmpty ? trg(_s, 'emptyText') : prev.text!,
            style: display(22, color: C.yellow), textAlign: TextAlign.center),
      ]);
    } else if (mode == 'replica') {
      top = Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        SizedBox(height: 140, child: DrawingView(prev.strokes!)),
        const SizedBox(width: 12),
        Expanded(child: Text(trg(_s, 'copyThis'), style: display(20, color: C.yellow))),
      ]);
    } else {
      top = Text(trg(_s, 'drawFromMemory'), style: display(20, color: C.yellow), textAlign: TextAlign.center);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(children: [
        header,
        top,
        const SizedBox(height: 8),
        Expanded(child: DrawingPad(strokes: strokes)),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _submit, child: Text(trg(_s, 'send')))),
      ]),
    );
  }

  Widget _peek() => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Text(trg(_s, 'memorize'), style: display(24, color: C.yellow)),
          const SizedBox(height: 8),
          Text('$secondsLeft', style: display(48, color: C.pink)),
          const SizedBox(height: 8),
          Expanded(child: Center(child: DrawingView(steps.last.strokes!))),
        ]),
      );

  String _stepTitle(_Step st) {
    final name = st.author == null ? '' : playerName(st.author!);
    switch (st.kind) {
      case _Kind.prompt:
        return st.author == null ? trg(_s, 'appPhrase') : trg(_s, 'wrote', {'name': name});
      case _Kind.drawing:
        return trg(_s, 'drew', {'name': name});
      case _Kind.description:
        return trg(_s, 'described', {'name': name});
    }
  }

  Widget _stepContent(_Step st, {bool big = true}) {
    if (st.kind == _Kind.drawing) {
      return st.strokes!.isEmpty
          ? BigCard(trg(_s, 'empty'), fontSize: 20)
          : DrawingView(st.strokes!);
    }
    return BigCard(st.text!.isEmpty ? trg(_s, 'emptyText') : st.text!,
        fontSize: big ? 30 : 22, color: st.kind == _Kind.prompt ? C.surface2 : C.surface);
  }

  Widget _stepHeader(_Step st) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (st.author != null) ...[AvatarImg(st.author!.avatar, size: 36), const SizedBox(width: 8)],
        Flexible(child: Text(_stepTitle(st), style: display(20), overflow: TextOverflow.ellipsis)),
      ]);

  Widget _reveal() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(8),
        child: Text('${trg(_s, 'reveal')} · ${page + 1}/${steps.length}', style: display(22, color: C.yellow)),
      ),
      Expanded(
        child: PageView.builder(
          controller: pageCtrl,
          itemCount: steps.length,
          onPageChanged: (p) {
            setState(() => page = p);
            Sfx.play('flip');
          },
          itemBuilder: (c, i) => Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _stepHeader(steps[i]),
              const SizedBox(height: 12),
              Expanded(child: Center(child: _stepContent(steps[i]))),
            ]),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: page < steps.length - 1
            ? SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => pageCtrl.nextPage(
                      duration: const Duration(milliseconds: 350), curve: Curves.easeOut),
                  child: Text(trg(_s, 'tapToSeeNext')),
                ),
              )
            : SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => setState(() => phase = _Phase.all),
                  icon: const Icon(Icons.view_list_rounded),
                  label: Text(trg(_s, 'seeAll')),
                ),
              ),
      ),
    ]);
  }

  Widget _all() {
    return Column(children: [
      Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: steps.length,
          separatorBuilder: (c, i) => const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Icon(Icons.arrow_downward_rounded, color: C.muted),
          ),
          itemBuilder: (c, i) => Column(children: [
            _stepHeader(steps[i]),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: _stepContent(steps[i], big: false),
            ),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                final authors = <Player>[];
                for (final st in steps) {
                  if (st.author != null && !authors.any((a) => a.id == st.author!.id)) authors.add(st.author!);
                }
                final sel = await pickPlayers(context, players: authors, title: trg(_s, 'bestWho'));
                if (sel == null || sel.isEmpty || !mounted) return;
                setState(() => award(raw, sel.first.id));
                Sfx.play('correct');
              },
              icon: const Icon(Icons.how_to_vote_rounded),
              label: Text(trg(_s, 'voteBest')),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => phase = _Phase.config),
                child: Text(trg(_s, 'anotherChain')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: () => finishGame(context, id, raw),
                child: Text(tr('finishGame')),
              ),
            ),
          ]),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (phase) {
      _Phase.config => _config(),
      _Phase.pass => PassPhone(player: current, onReady: _beginTurn),
      _Phase.peek => _peek(),
      _Phase.work => _work(),
      _Phase.reveal => _reveal(),
      _Phase.all => _all(),
    };
    return GameShell(gameId: id, raw: raw, body: body);
  }
}
