"use strict";

class ShogridView {
  constructor(root) {
    this.root = root;
    this.board = root.querySelector("#board");
    this.hand = root.querySelector("#hand");
    this.status = root.querySelector("#status");
    this.pass = root.querySelector("#pass");
    this.resetButton = root.querySelector("#reset");
    this.turnLabel = root.querySelector("#turn");
    this.kiLabel = root.querySelector("#ki");
  }

  bind(game) {
    this.resetButton.addEventListener("click", () => game.reset());
    this.pass.addEventListener("click", () => game.endTurn());
  }

  setMoving(moving) {
    this.pass.disabled = this.resetButton.disabled = moving;
  }

  async slidePiece(from, to) {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const origin = this.board.querySelector('[data-square="' + from + '"]');
    const destination = this.board.querySelector('[data-square="' + to + '"]');
    const token = origin?.querySelector(".piece-token");
    if (!token?.animate || !destination) return;
    const start = origin.getBoundingClientRect();
    const end = destination.getBoundingClientRect();
    const offset = "translate(" + (end.left - start.left) + "px, " + (end.top - start.top) + "px)";
    origin.classList.add("sliding");
    try {
      await token.animate([{transform: "translate(0, 0)"}, {transform: offset}],
        {duration: 240, easing: "cubic-bezier(.2,.75,.25,1)", fill: "forwards"}).finished;
    } catch {
      // A cancelled animation still resolves the move.
    } finally {
      origin.classList.remove("sliding");
    }
  }

  render(game, message) {
    const {squares, players, turn, selected, armed, winner} = game;
    const focused = this.root.activeElement?.dataset.square;
    const player = players[turn];
    this.turnLabel.textContent = winner === null ? "Tour · " + teams[turn] : "Victoire · " + teams[winner];
    this.kiLabel.textContent = "Ki " + player.ki + " / 3";
    this.pass.disabled = winner !== null;
    this.board.replaceChildren(...squares.map((_, offset) => {
      const index = squares.length - 1 - offset;
      const piece = squares[index];
      const [row, column] = coordinates(index);
      const button = this.root.createElement("button");
      const target = winner === null && game.legal(selected, index);
      button.dataset.square = index;
      button.className = "square";
      button.classList.toggle("alt", (row + column) % 2 === 1);
      button.classList.toggle("target", target);
      button.classList.toggle("selected", index === selected);
      button.setAttribute("aria-pressed", String(index === selected));
      button.setAttribute("aria-label", "Case " + (row + 1) + ", " + (column + 1) +
        (piece ? " · " + units[piece.unit][2] + " " + teams[piece.team] : "") + (target ? " · cible valide" : ""));
      if (piece) {
        const [symbol, badge] = units[piece.unit];
        button.classList.add(piece.team === 0 ? "ivory" : "verm");
        const token = this.root.createElement("span");
        token.className = "piece-token";
        token.append(symbol);
        const label = this.root.createElement("small");
        label.textContent = badge;
        token.append(label);
        button.append(token);
      }
      button.addEventListener("click", () => game.choose(index));
      return button;
    }));
    if (focused !== undefined) this.board.querySelector(`[data-square="${focused}"]`)?.focus({preventScroll: true});
    this.hand.replaceChildren(...player.hand.map(card => {
      const [name, cost, description] = cards[card];
      const button = this.root.createElement("button");
      button.className = "card card-" + card + (armed === card ? " active" : "");
      button.setAttribute("aria-pressed", String(armed === card));
      button.disabled = winner !== null || player.ki < cost;
      button.title = description;
      button.setAttribute("aria-label", name + ", " + cost + " Ki. " + description);
      const icon = this.root.createElement("span");
      icon.className = "card-icon";
      icon.textContent = cardSymbols[card];
      icon.setAttribute("aria-hidden", "true");
      const title = this.root.createElement("strong");
      title.textContent = name;
      const costLabel = this.root.createElement("span");
      costLabel.className = "card-cost";
      costLabel.textContent = cost + " Ki";
      button.append(costLabel, icon, title);
      button.addEventListener("click", () => game.play(card));
      return button;
    }));
    if (!player.hand.length) this.hand.textContent = "Aucune carte en main.";
    this.status.textContent = message;
  }
}

const shogridView = new ShogridView(document);
shogridView.bind(new ShogridGame(shogridView));
