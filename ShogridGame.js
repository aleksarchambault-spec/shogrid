"use strict";

const units = {
  shogun: ["⚔", "SHŌ", "Shogun"], samurai: ["刀", "SAM", "Samurai"],
  ninja: ["✦", "NIN", "Ninja"], archer: ["弓", "ARC", "Archer"]
};
const teams = ["Ivoire", "Vermillon"];
const cardSymbols = {strike: "ϟ", wind: "≋", clarity: "▤"};
const cards = {
  strike: ["Frappe éclair", 2, "Capturez une pièce ennemie adjacente."],
  wind: ["Souffle du vent", 1, "Déplacez une pièce d’une case dans toute direction."],
  clarity: ["Esprit clair", 3, "Piochez jusqu’à deux cartes et gagnez 1 Ki."]
};
const initialHand = ["strike", "wind", "clarity"];
const ranks = [
  ["samurai", "ninja", "shogun", "archer", "ninja", "samurai"],
  ["samurai", "ninja", "archer", "shogun", "ninja", "samurai"]
];
const coordinates = index => [Math.floor(index / 6), index % 6];
class ShogridGame {
  constructor(view) {
    this.view = view;
    this.moving = false;
    this.reset();
  }

  reset() {
    this.squares = Array(36).fill(null);
    ranks.forEach((rank, team) => rank.forEach((unit, column) => {
      this.squares[team * 30 + column] = {unit, team};
    }));
    this.players = teams.map(() => ({ki: 3, hand: [...initialHand], deck: ["wind", "strike", "clarity", "wind"]}));
    this.turn = 0;
    this.selected = this.armed = this.winner = null;
    this.view.render(this, "Choisissez une pièce, puis une case marquée.");
  }
  legal(from, to) {
    if (from === null || from === to || this.squares[from]?.team !== this.turn || this.squares[to]?.team === this.turn) return false;
    const [a, b] = coordinates(from);
    const [c, d] = coordinates(to);
    const row = Math.abs(c - a), column = Math.abs(d - b);
    const step = Math.max(row, column);
    if (this.armed === "strike") return step === 1 && Boolean(this.squares[to]);
    if (this.armed === "wind") return step === 1;
    switch (this.squares[from].unit) {
      case "shogun": return step === 1;
      case "samurai": return row + column === 1;
      case "ninja": return row === 1 && column === 1;
      case "archer": return step === 2 && (row === 0 || column === 0 || row === column)
        && !this.squares[from + (to - from) / 2];
    }
  }
  spend(card) {
    const player = this.players[this.turn];
    player.ki -= cards[card][1];
    player.hand.splice(player.hand.indexOf(card), 1);
  }
  endTurn(message = "Choisissez une pièce.") {
    this.turn = 1 - this.turn;
    this.players[this.turn].ki = 3;
    this.selected = this.armed = null;
    this.view.render(this, message);
  }
  async choose(index) {
    if (this.moving || this.winner !== null) return;
    if (this.squares[index]?.team === this.turn) {
      this.selected = this.selected === index ? null : index;
      this.view.render(this, this.selected === null ? "Choisissez une pièce." : "Choisissez une case marquée.");
      return;
    }
    if (!this.legal(this.selected, index)) return;
    if (this.armed !== "strike") {
      this.moving = true;
      this.view.setMoving(true);
      try {
        await this.view.slidePiece(this.selected, index);
      } finally {
        this.moving = false;
        this.view.setMoving(false);
      }
    }
    const target = this.squares[index];
    const action = this.armed;
    if (action) this.spend(action);
    if (action === "strike") {
      this.squares[index] = null;
    } else {
      this.squares[index] = this.squares[this.selected];
      this.squares[this.selected] = null;
    }
    this.armed = null;
    if (target?.unit === "shogun") {
      this.winner = this.turn;
      this.selected = null;
      this.view.render(this, teams[this.turn] + " gagne en capturant le Shogun adverse.");
    } else if (action === "strike") {
      this.view.render(this, "Capture réussie. Vous pouvez encore déplacer une pièce.");
    } else {
      this.endTurn();
    }
  }
  play(card) {
    const player = this.players[this.turn];
    if (this.moving || this.winner !== null || player.ki < cards[card][1] || !player.hand.includes(card)) return;
    if (card === "clarity") {
      this.spend(card);
      const drawn = player.deck.splice(0, 2);
      player.hand.push(...drawn);
      player.ki = Math.min(3, player.ki + 1);
      this.armed = null;
      this.view.render(this, drawn.length + " carte(s) piochée(s). Vous gagnez 1 Ki.");
      return;
    }
    this.armed = this.armed === card ? null : card;
    this.view.render(this, this.armed ? cards[card][2] : "Carte désélectionnée.");
  }
}
