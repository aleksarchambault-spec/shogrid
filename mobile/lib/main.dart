import 'package:flutter/material.dart';
import 'game.dart';

void main() => runApp(const ShogridApp());

const green = Color(0xff182720);
const gold = Color(0xffedce77);
const ivory = Color(0xfffff1c8);
const vermilion = Color(0xffffad99);
const slideDuration = Duration(milliseconds: 240);

class ShogridApp extends StatelessWidget {
  const ShogridApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Shōgrid',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: green,
      colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: Brightness.dark),
    ),
    home: const DuelScreen(),
  );
}

class DuelScreen extends StatefulWidget {
  const DuelScreen({super.key});

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

class _DuelScreenState extends State<DuelScreen> {
  final game = ShogridGame();
  int? destination;

  Future<void> tapSquare(int cell) async {
    if (destination != null || game.winner != null) return;
    if (game.board[cell]?.team == game.turn) {
      setState(() => game.choosePiece(cell));
      return;
    }
    if (!game.legal(cell)) return;
    if (game.armed != Tactic.strike && !MediaQuery.disableAnimationsOf(context)) {
      setState(() => destination = cell);
      await Future<void>.delayed(slideDuration);
      if (!mounted) return;
    }
    setState(() {
      game.move(cell);
      destination = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final side = ShogridGame.teams[game.turn];
    final enabled = destination == null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shōgrid'),
        actions: [
          IconButton(
            tooltip: 'Règles',
            onPressed: showRules,
            icon: const Icon(Icons.help_outline),
          ),
          IconButton(
            tooltip: 'Nouvelle partie',
            onPressed: enabled ? () => setState(game.reset) : null,
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(game.winner == null ? 'Tour · $side' : 'Victoire · $side',
                    style: TextStyle(fontSize: 19, color: game.turn == 0 ? ivory : vermilion)),
                  Text('Ki ${game.current.ki} / 3'),
                ]),
                const SizedBox(height: 12),
                AspectRatio(aspectRatio: 1, child: buildBoard()),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Semantics(liveRegion: true, child: Text(game.message)),
                ),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Votre main', style: Theme.of(context).textTheme.titleMedium),
                  TextButton(
                    onPressed: enabled && game.winner == null ? () => setState(game.pass) : null,
                    child: const Text('Passer le tour'),
                  ),
                ]),
                if (game.current.hand.isEmpty) const Text('Aucune carte en main.'),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: [
                    for (final card in game.current.hand) buildCard(card),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildBoard() => LayoutBuilder(builder: (context, constraints) {
    final edge = constraints.maxWidth / 6;
    final from = game.selected;
    final to = destination;
    final movingPiece = to == null || from == null ? null : game.board[from];
    return Stack(children: [
      for (var cell = 0; cell < 36; cell++)
        Positioned(
          left: (5 - cell % 6) * edge,
          top: (5 - cell ~/ 6) * edge,
          width: edge, height: edge,
          child: buildSquare(cell, hidePiece: movingPiece != null && cell == from),
        ),
      if (from != null && movingPiece != null && to != null)
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: slideDuration,
          curve: Curves.easeOutCubic,
          builder: (context, progress, child) {
            final col = from % 6 + (to % 6 - from % 6) * progress;
            final row = from ~/ 6 + (to ~/ 6 - from ~/ 6) * progress;
            return Positioned(
              left: (5 - col) * edge, top: (5 - row) * edge,
              width: edge, height: edge, child: child!,
            );
          },
          child: IgnorePointer(child: Center(child: pieceSymbol(movingPiece))),
        ),
    ]);
  });

  Widget buildSquare(int cell, {required bool hidePiece}) {
    final piece = game.board[cell];
    final marked = game.legal(cell);
    final selected = cell == game.selected;
    final dark = (cell ~/ 6 + cell % 6).isOdd;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Semantics(
        button: true,
        selected: selected,
        label: 'Case ${cell ~/ 6 + 1}, ${cell % 6 + 1}'
            '${piece == null ? '' : ', ${piece.unit.label} ${ShogridGame.teams[piece.team]}'}'
            '${marked ? ', cible valide' : ''}',
        child: Material(
          color: dark ? const Color(0xff23372c) : const Color(0xff31443a),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(
              color: selected ? gold : marked ? const Color(0xffa6cc9a) : Colors.transparent,
              width: 2,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: destination == null && game.winner == null ? () => tapSquare(cell) : null,
            child: Center(child: piece == null || hidePiece ? null : pieceSymbol(piece)),
          ),
        ),
      ),
    );
  }

  Widget pieceSymbol(Piece piece) => ExcludeSemantics(
    child: Text(piece.unit.symbol,
      style: TextStyle(fontSize: 24, color: piece.team == 0 ? ivory : vermilion)),
  );

  Widget buildCard(Tactic card) => Tooltip(
    message: card.effect,
    child: SizedBox.square(
      dimension: 94,
      child: OutlinedButton(
        onPressed: destination == null && game.canPlay(card) ? () => setState(() => game.play(card)) : null,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(4),
          side: BorderSide(color: game.armed == card ? gold : const Color(0xff778977)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('${card.cost} Ki', style: const TextStyle(fontSize: 12)),
          Text(card.symbol, style: const TextStyle(fontSize: 25)),
          Text(card.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
        ]),
      ),
    ),
  );

  void showRules() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Règles du duel', style: Theme.of(context).textTheme.headlineSmall),
          const Text('À deux sur le même écran. Capturez le Shogun adverse pour gagner.'),
          const SizedBox(height: 12),
          const Text('Shogun · 1 case dans toute direction.\n'
              'Samurai · 1 case à l’horizontale ou à la verticale.\n'
              'Ninja · 1 case en diagonale.\n'
              'Archer · 2 cases en ligne droite ou en diagonale, sans sauter.'),
          const SizedBox(height: 12),
          const Text('Le déplacement termine le tour. Votre Ki revient à 3 à votre prochain tour.'),
          for (final card in Tactic.values)
            ListTile(contentPadding: EdgeInsets.zero, title: Text(card.label), subtitle: Text(card.effect)),
        ]),
      ),
    ),
  );
}
