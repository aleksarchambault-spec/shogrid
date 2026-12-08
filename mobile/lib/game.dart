import 'dart:math' as math;

enum Unit {
  samurai('刀', 'Samurai'), ninja('✦', 'Ninja'),
  shogun('⚔', 'Shogun'), archer('弓', 'Archer');
  const Unit(this.symbol, this.label);
  final String symbol, label;
}

enum Tactic {
  strike('ϟ', 'Frappe éclair', 2, 'Capturez une pièce ennemie adjacente.'),
  wind('≋', 'Souffle du vent', 1, 'Déplacez une pièce d’une case dans toute direction.'),
  clarity('▤', 'Esprit clair', 3, 'Piochez jusqu’à deux cartes et gagnez 1 Ki.');
  const Tactic(this.symbol, this.label, this.cost, this.effect);
  final String symbol, label, effect;
  final int cost;
}

class Piece {
  const Piece(this.unit, this.team);
  final Unit unit;
  final int team;
}

class Player {
  int ki = 3;
  final hand = [...Tactic.values];
  final deck = [Tactic.wind, Tactic.strike, Tactic.clarity, Tactic.wind];
}

class ShogridGame {
  ShogridGame() { reset(); }

  static const teams = ['Ivoire', 'Vermillon'];
  final board = List<Piece?>.filled(36, null);
  late List<Player> players;
  int turn = 0;
  int? selected, winner;
  Tactic? armed;
  String message = '';
  Player get current => players[turn];

  void reset() {
    board.fillRange(0, 36, null);
    const ranks = [
      [Unit.samurai, Unit.ninja, Unit.shogun, Unit.archer, Unit.ninja, Unit.samurai],
      [Unit.samurai, Unit.ninja, Unit.archer, Unit.shogun, Unit.ninja, Unit.samurai],
    ];
    for (var team = 0; team < ranks.length; team++) {
      for (var column = 0; column < 6; column++) {
        board[team * 30 + column] = Piece(ranks[team][column], team);
      }
    }
    players = [Player(), Player()];
    turn = 0;
    selected = winner = null;
    armed = null;
    message = 'Choisissez une pièce.';
  }

  bool legal(int to) {
    final from = selected;
    if (winner != null || from == null || from == to || board[to]?.team == turn) return false;
    final row = (from ~/ 6 - to ~/ 6).abs();
    final col = (from % 6 - to % 6).abs();
    final step = math.max(row, col);
    if (armed == Tactic.strike) return step == 1 && board[to] != null;
    if (armed == Tactic.wind) return step == 1;
    return switch (board[from]?.unit) {
      Unit.shogun => step == 1,
      Unit.samurai => row + col == 1,
      Unit.ninja => row == 1 && col == 1,
      Unit.archer => step == 2 && (row == 0 || col == 0 || row == col)
          && board[(from + to) ~/ 2] == null,
      null => false,
    };
  }

  void choosePiece(int index) {
    if (winner != null || board[index]?.team != turn) return;
    selected = selected == index ? null : index;
    message = selected == null ? 'Choisissez une pièce.' : 'Choisissez une case marquée.';
  }

  void move(int to) {
    if (!legal(to)) return;
    final target = board[to];
    final action = armed;
    if (action != null) _spend(action);
    if (action == Tactic.strike) {
      board[to] = null;
    } else {
      board[to] = board[selected!];
      board[selected!] = null;
    }
    armed = null;
    if (target?.unit == Unit.shogun) {
      winner = turn;
      selected = null;
      message = '${teams[turn]} gagne en capturant le Shogun adverse.';
    } else if (action == Tactic.strike) {
      message = 'Capture réussie. Vous pouvez encore déplacer une pièce.';
    } else {
      pass();
    }
  }

  void pass() {
    if (winner != null) return;
    turn = 1 - turn;
    current.ki = 3;
    selected = null;
    armed = null;
    message = 'Choisissez une pièce.';
  }

  bool canPlay(Tactic card) =>
      winner == null && current.ki >= card.cost && current.hand.contains(card);

  void play(Tactic card) {
    if (!canPlay(card)) return;
    if (card == Tactic.clarity) {
      _spend(card);
      final count = math.min(2, current.deck.length);
      current.hand.addAll(current.deck.take(count));
      current.deck.removeRange(0, count);
      current.ki++;
      armed = null;
      message = 'Cartes piochées : $count. Vous gagnez 1 Ki.';
    } else {
      armed = armed == card ? null : card;
      message = armed?.effect ?? 'Carte désélectionnée.';
    }
  }

  void _spend(Tactic card) {
    current.ki -= card.cost;
    current.hand.remove(card);
  }
}
