import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'common.dart';
import 'drawing_canvas.dart';

const Strings _s = {
  'es': {
    'mode': 'Versión',
    'classic': 'Clásico',
    'replica': 'Réplica',
    'memory': 'De memoria',
    'hide': 'Escondite',
    'classicDesc': 'Frase → dibujo → descripción → dibujo…',
    'replicaDesc': 'Solo dibujos: copias el anterior viéndolo',
    'memoryDesc': 'Solo dibujos: lo ves unos segundos y lo dibujas de memoria',
    'hideDesc': 'El original se parte en trozos; cada uno ve y dibuja solo el suyo, y al final se juntan',
    'source': 'Cómo empieza',
    'srcApp': 'Frase de la app',
    'srcPlayer': 'Frase de un jugador',
    'srcFree': 'Dibujo libre',
    'srcExample': 'Dibujo de ejemplo',
    'drawTime': 'Tiempo para dibujar',
    'peekTime': 'Tiempo para memorizar',
    'startChain': 'Empezar cadena',
    'writePhrase': 'Escribe una frase para dibujar (cuanto más absurda, mejor)',
    'drawThis': 'Dibuja esto',
    'drawAnything': 'Dibuja lo que quieras (y no digas qué es)',
    'drawOriginal': 'Dibuja el original. Que nadie más lo vea',
    'copyThis': 'Copia este dibujo',
    'memorize': 'Memoriza este dibujo',
    'drawFromMemory': 'Ahora dibújalo de memoria',
    'describe': '¿Qué es esto? Descríbelo en una frase',
    'describeHint': 'Es un…',
    'send': 'Listo, pasar',
    'step': 'Paso {i} de {n}',
    'drew': 'Dibujo de {name}',
    'described': '{name} describió:',
    'wrote': '{name} escribió:',
    'appPhrase': 'La app eligió:',
    'appDrawing': 'Juerga puso: {name}',
    'reveal': 'La revelación',
    'voteBest': 'Votar mejor aporte',
    'bestWho': '¿Quién hizo el mejor aporte?',
    'anotherChain': 'Otra cadena',
    'timeLeft': '{n} s',
    'empty': '(no dibujó nada, cobarde)',
    'emptyText': '(no escribió nada)',
    'otherExample': 'Otro dibujo',
    'exampleSecret': 'Solo lo verán los que tengan que verlo',
    'drawPiece': 'Dibuja este trozo tal cual',
    'pieceN': 'Trozo {i} de {n}',
    'original': 'Original',
    'rebuilt': 'Lo que salió',
    'pieces': '{n} trozos ({r}×{c})',
    'pause': 'Pausa',
    'play': 'Seguir',
    'replay': 'Repetir',
    'skip': 'Saltar al final',
  },
  'en': {
    'mode': 'Version',
    'classic': 'Classic',
    'replica': 'Replica',
    'memory': 'From memory',
    'hide': 'Hide and seek',
    'classicDesc': 'Phrase → drawing → description → drawing…',
    'replicaDesc': 'Drawings only: copy the previous one while seeing it',
    'memoryDesc': 'Drawings only: see it for a few seconds, then draw it from memory',
    'hideDesc': 'The original is cut into pieces; each player sees and draws only theirs, then they are put together',
    'source': 'How it starts',
    'srcApp': 'App phrase',
    'srcPlayer': 'Player phrase',
    'srcFree': 'Free drawing',
    'srcExample': 'Example drawing',
    'drawTime': 'Time to draw',
    'peekTime': 'Time to memorize',
    'startChain': 'Start chain',
    'writePhrase': 'Write a phrase to draw (the more absurd the better)',
    'drawThis': 'Draw this',
    'drawAnything': 'Draw whatever you want (and don\'t say what it is)',
    'drawOriginal': 'Draw the original. Nobody else looks',
    'copyThis': 'Copy this drawing',
    'memorize': 'Memorize this drawing',
    'drawFromMemory': 'Now draw it from memory',
    'describe': 'What is this? Describe it in one sentence',
    'describeHint': 'It\'s a…',
    'send': 'Done, pass it on',
    'step': 'Step {i} of {n}',
    'drew': '{name}\'s drawing',
    'described': '{name} described:',
    'wrote': '{name} wrote:',
    'appPhrase': 'The app picked:',
    'appDrawing': 'Juerga drew: {name}',
    'reveal': 'The reveal',
    'voteBest': 'Vote best contribution',
    'bestWho': 'Who made the best contribution?',
    'anotherChain': 'Another chain',
    'timeLeft': '{n} s',
    'empty': '(drew nothing, coward)',
    'emptyText': '(wrote nothing)',
    'otherExample': 'Another drawing',
    'exampleSecret': 'Only those who need to will see it',
    'drawPiece': 'Draw this piece exactly',
    'pieceN': 'Piece {i} of {n}',
    'original': 'Original',
    'rebuilt': 'What came out',
    'pieces': '{n} pieces ({r}×{c})',
    'pause': 'Pause',
    'play': 'Resume',
    'replay': 'Replay',
    'skip': 'Skip to end',
  },
};

// ---------------------------------------------------------------------------
// Modelo de la cadena
// ---------------------------------------------------------------------------

enum _Kind { prompt, drawing, description, image }

class _Step {
  final Player? author;
  final _Kind kind;
  final String? text; // frase, descripción o id del dibujo de ejemplo
  final List<Stroke>? strokes;
  _Step({this.author, required this.kind, this.text, this.strokes});
  bool get isVisual => kind == _Kind.drawing || kind == _Kind.image;
}

/// Un turno de la cola: un jugador hace un paso de la cadena, dibuja el
/// original del Escondite o dibuja un trozo.
class _Turn {
  final Player player;
  final bool artist;
  final int? piece;
  _Turn(this.player, {this.artist = false, this.piece});
}

class _Example {
  final String id;
  final String es;
  final String en;
  _Example(this.id, this.es, this.en);
  String get name => lang == 'en' ? en : es;
}

enum _Phase { config, pass, peek, work, reveal }

class DrawingGame extends StatefulWidget {
  const DrawingGame({super.key});
  @override
  State<DrawingGame> createState() => _DrawingGameState();
}

class _DrawingGameState extends State<DrawingGame> {
  static const id = 'drawing';
  final raw = <String, num>{};
  List<String>? prompts;
  List<_Example>? examples;

  String mode = 'classic';
  String source = 'app';
  int drawTime = 60;
  int peekTime = 5;
  int? exampleIdx;

  _Phase phase = _Phase.config;
  List<_Turn> turns = [];
  int turn = 0;
  final steps = <_Step>[];

  // Escondite
  int rows = 1, cols = 1;
  final pieces = <int, (Player, List<Stroke>)>{};

  // trabajo en curso
  List<Stroke> strokes = [];
  final textCtrl = TextEditingController();
  Timer? _timer;
  int secondsLeft = 0;

  // reproducción final
  final scrollCtrl = ScrollController();
  Timer? _playTimer;
  int shown = 0;
  bool playing = false;
  bool done = false;

  bool get hideMode => mode == 'hide';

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
    rootBundle.loadString('assets/drawings/index.json').then((raw) {
      if (!mounted) return;
      final list = (jsonDecode(raw) as List)
          .map((e) => _Example(e['id'].toString(), e['es'].toString(), e['en'].toString()))
          .toList();
      setState(() => examples = list);
      if (source == 'example') _pickExample();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _playTimer?.cancel();
    textCtrl.dispose();
    scrollCtrl.dispose();
    super.dispose();
  }

  void _saveCfg() => context.read<AppState>().saveConfig(id, {
    'mode': mode,
    'source': source,
    'drawTime': drawTime,
    'peekTime': peekTime,
  });

  void _pickExample() {
    if (examples == null || examples!.isEmpty) return;
    setState(() => exampleIdx = context.read<AppState>().draw('$id:ex', examples!.length));
  }

  // --------------------------------------------------------------- arranque
  void _startChain() {
    _saveCfg();
    steps.clear();
    pieces.clear();
    _playTimer?.cancel();
    final order = [...sessionPlayers(context)]..shuffle(rng);
    turns = [];
    turn = 0;

    if (source == 'app') {
      final i = context.read<AppState>().draw(id, prompts!.length);
      steps.add(_Step(kind: _Kind.prompt, text: prompts![i]));
    } else if (source == 'example') {
      if (exampleIdx == null) _pickExample();
      steps.add(_Step(kind: _Kind.image, text: examples![exampleIdx!].id));
    }

    if (hideMode) {
      // Con dibujo de ejemplo dibujan trozos todos; si no, el primero hace el
      // original (con la frase de la app o libre) y no dibuja trozo.
      var drawers = order;
      if (source != 'example') {
        turns.add(_Turn(order.first, artist: true));
        drawers = order.sublist(1);
      }
      if (drawers.isEmpty) drawers = [order.first];
      final (r, c) = gridFor(drawers.length);
      rows = r;
      cols = c;
      for (var k = 0; k < r * c; k++) {
        turns.add(_Turn(drawers[k % drawers.length], piece: k));
      }
    } else {
      turns = [for (final p in order) _Turn(p)];
    }
    setState(() => phase = _Phase.pass);
  }

  _Turn get current => turns[turn];

  /// Qué le toca hacer al jugador actual en la cadena normal.
  _Kind get _task {
    if (current.artist || current.piece != null) return _Kind.drawing;
    if (steps.isEmpty) return source == 'free' ? _Kind.drawing : _Kind.prompt;
    final prev = steps.last;
    if (mode != 'classic') return _Kind.drawing;
    return prev.isVisual ? _Kind.description : _Kind.drawing;
  }

  void _beginTurn() {
    strokes = [];
    textCtrl.clear();
    final needsPeek =
        !hideMode && _task == _Kind.drawing && mode == 'memory' && steps.isNotEmpty && steps.last.isVisual;
    if (needsPeek) {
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
    final t = current;
    if (t.piece != null) {
      pieces[t.piece!] = (t.player, [...strokes]);
    } else if (_task == _Kind.drawing) {
      steps.add(_Step(author: t.player, kind: _Kind.drawing, strokes: [...strokes]));
    } else {
      steps.add(_Step(author: t.player, kind: _task, text: textCtrl.text.trim()));
    }
    FocusScope.of(context).unfocus();
    if (turn + 1 >= turns.length) {
      Sfx.play('win');
      setState(() => phase = _Phase.reveal);
      _startPlayback();
    } else {
      setState(() {
        turn++;
        phase = _Phase.pass;
      });
    }
  }

  // ------------------------------------------------------ reproducción final
  int get _totalItems => hideMode ? rows * cols : steps.length;

  void _startPlayback() {
    _playTimer?.cancel();
    setState(() {
      shown = hideMode ? 0 : 1;
      playing = true;
      done = false;
    });
    if (scrollCtrl.hasClients) scrollCtrl.jumpTo(0);
    _scheduleNext(first: true);
  }

  void _scheduleNext({bool first = false}) {
    _playTimer?.cancel();
    if (!playing) return;
    if (shown >= _totalItems) {
      setState(() {
        done = true;
        playing = false;
      });
      return;
    }
    int ms;
    if (hideMode) {
      ms = first ? 1800 : 750;
    } else {
      ms = steps[shown - 1].isVisual ? 3200 : 2600;
    }
    _playTimer = Timer(Duration(milliseconds: ms), () {
      if (!mounted) return;
      setState(() => shown++);
      Sfx.play(hideMode ? 'tick' : 'flip');
      if (!hideMode) _scrollToEnd();
      _scheduleNext();
    });
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scrollCtrl.hasClients) return;
      scrollCtrl.animateTo(
        scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 1400),
        curve: Curves.easeInOut,
      );
    });
  }

  void _togglePlay() {
    if (playing) {
      _playTimer?.cancel();
      setState(() => playing = false);
    } else {
      setState(() => playing = true);
      _scheduleNext();
    }
  }

  void _skipToEnd() {
    _playTimer?.cancel();
    setState(() {
      shown = _totalItems;
      playing = false;
      done = true;
    });
    if (!hideMode) _scrollToEnd();
  }

  // ---------------------------------------------------------------- vistas
  Widget _config() {
    if (prompts == null || examples == null) return const LoadingView();
    final ex = exampleIdx == null ? null : examples![exampleIdx!];
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Center(child: Text('🎨', style: TextStyle(fontSize: 64))),
              ChoiceRow<String>(
                label: trg(_s, 'mode'),
                options: const ['classic', 'replica', 'memory', 'hide'],
                value: mode,
                labelOf: (o) => trg(_s, o),
                onChanged: (v) => setState(() => mode = v),
              ),
              Text(trg(_s, '${mode}Desc'), style: const TextStyle(color: C.muted)),
              ChoiceRow<String>(
                label: trg(_s, 'source'),
                options: const ['app', 'player', 'free', 'example'],
                value: source,
                labelOf: (o) => trg(_s, switch (o) {
                  'app' => 'srcApp',
                  'player' => 'srcPlayer',
                  'free' => 'srcFree',
                  _ => 'srcExample',
                }),
                onChanged: (v) {
                  setState(() => source = v);
                  if (v == 'example' && exampleIdx == null) _pickExample();
                },
              ),
              if (source == 'example' && ex != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        SizedBox(width: 90, child: ExampleImage(ex.id)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(ex.name, style: display(20)),
                              Text(trg(_s, 'exampleSecret'), style: const TextStyle(color: C.muted, fontSize: 12)),
                              TextButton.icon(
                                onPressed: _pickExample,
                                icon: const Icon(Icons.refresh),
                                label: Text(trg(_s, 'otherExample')),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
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
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _startChain,
              icon: const Icon(Icons.brush_rounded),
              label: Text(trg(_s, 'startChain')),
            ),
          ),
        ),
      ],
    );
  }

  Widget _visual(_Step st) {
    if (st.kind == _Kind.image) return ExampleImage(st.text!);
    return st.strokes!.isEmpty ? BigCard(trg(_s, 'empty'), fontSize: 20) : DrawingView(st.strokes!);
  }

  Widget _prevContent({double? maxHeight}) {
    final prev = steps.last;
    if (prev.isVisual) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight ?? double.infinity),
        child: Center(child: _visual(prev)),
      );
    }
    return BigCard(prev.text!.isEmpty ? trg(_s, 'emptyText') : prev.text!, fontSize: 24, color: C.surface2);
  }

  Widget _timerPill() => drawTime > 0
      ? Pill(trg(_s, 'timeLeft', {'n': secondsLeft}), color: secondsLeft <= 5 ? C.red : C.cyan)
      : const SizedBox();

  // --- Escondite: original y trozos
  /// El original del Escondite: el dibujo de ejemplo o el que hizo el primero.
  _Step? get _origStep => steps.where((s) => s.isVisual).lastOrNull;
  double get _origAspect => _origStep?.kind == _Kind.image ? 1.0 : kCanvasAspect;
  double get _pieceAspect => _origAspect * rows / cols;

  Rect _pieceRect(int k) {
    final r = k ~/ cols, c = k % cols;
    return Rect.fromLTWH(c / cols, r / rows, 1 / cols, 1 / rows);
  }

  /// El original del Escondite pintado a un tamaño concreto.
  Widget _originalAt(Size full) {
    final o = _origStep;
    if (o == null) return SizedBox.fromSize(size: full);
    if (o.kind == _Kind.image) {
      return Container(
        color: Colors.white,
        child: Image.asset('assets/drawings/${o.text}.png', fit: BoxFit.fill, width: full.width, height: full.height),
      );
    }
    return CustomPaint(painter: DrawingPainter(o.strokes ?? const []), size: full);
  }

  Widget _original() => AspectRatio(
    aspectRatio: _origAspect,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: LayoutBuilder(builder: (c, box) => _originalAt(Size(box.maxWidth, box.maxHeight))),
    ),
  );

  Widget _rebuilt({required int visible}) => AspectRatio(
    aspectRatio: _origAspect,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: LayoutBuilder(
        builder: (c, box) {
          final w = box.maxWidth, h = box.maxHeight;
          return Stack(
            children: [
              Positioned.fill(child: Container(color: C.surface2)),
              for (var k = 0; k < rows * cols; k++)
                Positioned(
                  left: _pieceRect(k).left * w,
                  top: _pieceRect(k).top * h,
                  width: _pieceRect(k).width * w,
                  height: _pieceRect(k).height * h,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 450),
                    opacity: k < visible ? 1 : 0,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeOutBack,
                      scale: k < visible ? 1 : 0.4,
                      child: Container(
                        decoration: BoxDecoration(border: Border.all(color: Colors.black12, width: 0.8)),
                        child: CustomPaint(painter: DrawingPainter(pieces[k]?.$2 ?? const []), size: Size.infinite),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );

  Widget _work() {
    final task = _task;
    final t = current;
    final header = Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          AvatarImg(t.player.avatar, size: 34),
          const SizedBox(width: 8),
          Expanded(
            child: Text(playerName(t.player), style: display(18), overflow: TextOverflow.ellipsis),
          ),
          Text(
            t.piece != null
                ? trg(_s, 'pieceN', {'i': t.piece! + 1, 'n': rows * cols})
                : trg(_s, 'step', {'i': turn + 1, 'n': turns.length}),
            style: const TextStyle(color: C.muted),
          ),
          const SizedBox(width: 8),
          if (task == _Kind.drawing) _timerPill(),
        ],
      ),
    );

    if (task == _Kind.prompt || task == _Kind.description) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
        ],
      );
    }

    // Dibujar
    Widget top;
    double aspect = kCanvasAspect;
    if (t.piece != null) {
      aspect = _pieceAspect;
      top = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            height: 150,
            child: AspectRatio(
              aspectRatio: aspect,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: CropView(r: _pieceRect(t.piece!), builder: _originalAt),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(trg(_s, 'drawPiece'), style: display(20, color: C.yellow)),
          ),
        ],
      );
    } else if (t.artist) {
      top = steps.isNotEmpty && steps.last.kind == _Kind.prompt
          ? Column(
              children: [
                Text(trg(_s, 'drawOriginal'), style: const TextStyle(color: C.muted)),
                Text(
                  steps.last.text!,
                  style: display(22, color: C.yellow),
                  textAlign: TextAlign.center,
                ),
              ],
            )
          : Text(
              trg(_s, 'drawAnything'),
              style: display(20, color: C.yellow),
              textAlign: TextAlign.center,
            );
    } else if (steps.isEmpty) {
      top = Text(
        trg(_s, 'drawAnything'),
        style: display(20, color: C.yellow),
        textAlign: TextAlign.center,
      );
    } else if (!steps.last.isVisual) {
      final prev = steps.last;
      top = Column(
        children: [
          Text(trg(_s, 'drawThis'), style: const TextStyle(color: C.muted)),
          Text(
            prev.text!.isEmpty ? trg(_s, 'emptyText') : prev.text!,
            style: display(22, color: C.yellow),
            textAlign: TextAlign.center,
          ),
        ],
      );
    } else if (mode == 'replica') {
      top = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(height: 140, child: _visual(steps.last)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(trg(_s, 'copyThis'), style: display(20, color: C.yellow)),
          ),
        ],
      );
    } else {
      top = Text(
        trg(_s, 'drawFromMemory'),
        style: display(20, color: C.yellow),
        textAlign: TextAlign.center,
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        children: [
          header,
          top,
          const SizedBox(height: 8),
          Expanded(
            child: DrawingPad(strokes: strokes, aspect: aspect),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _submit, child: Text(trg(_s, 'send'))),
          ),
        ],
      ),
    );
  }

  Widget _peek() => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        Text(trg(_s, 'memorize'), style: display(24, color: C.yellow)),
        const SizedBox(height: 8),
        Text('$secondsLeft', style: display(48, color: C.pink)),
        const SizedBox(height: 8),
        Expanded(child: Center(child: _visual(steps.last))),
      ],
    ),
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
      case _Kind.image:
        final ex = examples?.where((e) => e.id == st.text).firstOrNull;
        return trg(_s, 'appDrawing', {'name': ex?.name ?? st.text});
    }
  }

  Widget _stepContent(_Step st) {
    if (st.isVisual) return _visual(st);
    return BigCard(
      st.text!.isEmpty ? trg(_s, 'emptyText') : st.text!,
      fontSize: 28,
      color: st.kind == _Kind.prompt ? C.surface2 : C.surface,
    );
  }

  Widget _stepHeader(_Step st) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      if (st.author != null) ...[AvatarImg(st.author!.avatar, size: 36), const SizedBox(width: 8)],
      if (st.author == null && st.kind == _Kind.image) ...[
        const Text('🎉', style: TextStyle(fontSize: 26)),
        const SizedBox(width: 8),
      ],
      Flexible(
        child: Text(_stepTitle(st), style: display(20), overflow: TextOverflow.ellipsis),
      ),
    ],
  );

  Widget _chainVideo() => ListView(
    controller: scrollCtrl,
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
    children: [
      for (var i = 0; i < shown && i < steps.length; i++)
        FadeSlideIn(
          key: ValueKey('step$i'),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              children: [
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Icon(Icons.arrow_downward_rounded, color: C.muted),
                  ),
                _stepHeader(steps[i]),
                const SizedBox(height: 10),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: _stepContent(steps[i])),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _hideVideo() {
    final authors = <Player>[];
    for (var k = 0; k < rows * cols; k++) {
      final a = pieces[k]?.$1;
      if (a != null && !authors.any((x) => x.id == a.id)) authors.add(a);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          trg(_s, 'original'),
          style: display(20, color: C.muted),
          textAlign: TextAlign.center,
        ),
        if (_origStep != null) Center(child: _stepHeader(_origStep!)),
        if (steps.isNotEmpty && steps.first.kind == _Kind.prompt)
          Text(
            steps.first.text!,
            style: const TextStyle(color: C.muted),
            textAlign: TextAlign.center,
          ),
        const SizedBox(height: 8),
        FadeSlideIn(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300),
            child: Center(child: _original()),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          trg(_s, 'rebuilt'),
          style: display(20, color: C.yellow),
          textAlign: TextAlign.center,
        ),
        Text(
          trg(_s, 'pieces', {'n': rows * cols, 'r': rows, 'c': cols}),
          style: const TextStyle(color: C.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 300),
          child: Center(child: _rebuilt(visible: shown)),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [for (final a in authors) PlayerBadge(a, size: 26)],
        ),
      ],
    );
  }

  Widget _reveal() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${trg(_s, 'reveal')} · ${shown.clamp(0, _totalItems)}/$_totalItems',
                  style: display(20, color: C.yellow),
                ),
              ),
              IconButton(tooltip: trg(_s, 'replay'), onPressed: _startPlayback, icon: const Icon(Icons.replay_rounded)),
              IconButton(
                tooltip: trg(_s, playing ? 'pause' : 'play'),
                onPressed: done ? null : _togglePlay,
                icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
              ),
              IconButton(
                tooltip: trg(_s, 'skip'),
                onPressed: done ? null : _skipToEnd,
                icon: const Icon(Icons.skip_next_rounded),
              ),
            ],
          ),
        ),
        Expanded(child: hideMode ? _hideVideo() : _chainVideo()),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          child: !done
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _voteBest,
                          icon: const Icon(Icons.how_to_vote_rounded),
                          label: Text(trg(_s, 'voteBest')),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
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
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _voteBest() async {
    final authors = <Player>[];
    void add(Player? p) {
      if (p != null && !authors.any((a) => a.id == p.id)) authors.add(p);
    }

    for (final st in steps) {
      add(st.author);
    }
    for (final v in pieces.values) {
      add(v.$1);
    }
    if (authors.isEmpty) return;
    final sel = await pickPlayers(context, players: authors, title: trg(_s, 'bestWho'));
    if (sel == null || sel.isEmpty || !mounted) return;
    setState(() => award(raw, sel.first.id));
    Sfx.play('correct');
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (phase) {
      _Phase.config => _config(),
      _Phase.pass => PassPhone(player: current.player, onReady: _beginTurn),
      _Phase.peek => _peek(),
      _Phase.work => _work(),
      _Phase.reveal => _reveal(),
    };
    return GameShell(gameId: id, raw: raw, body: body);
  }
}
