# Domino Engine

A stateless SWI-Prolog engine for the double-six domino set. The public
interface accepts a complete game state and derives the board from its play
history; callers do not need to maintain a separate board representation.
Alongside legal-move generation, the engine includes a deterministic bot with
five selectable strategy levels.

## Project structure

| File | Responsibility |
| --- | --- |
| `engine.pl` | Public API: `legal_moves/2` and `choose_move/3`. |
| `engine_input.pl` | Validates game states, seats, hands, and play records. |
| `engine_tile.pl` | Validates and normalizes tiles; looks up the other pip. |
| `engine_board.pl` | Derives the two open ends from the play history. |
| `engine_history.pl` | Builds a play timeline and infers partner ends and values revealed by passes. |
| `engine_rules.pl` | Generates legal moves and delegates bot move selection. |
| `engine_strategy.pl` | Implements the bot's cascading move-selection strategies. |
| `tests/` | PlUnit tests for tiles, boards, rules, history, strategies, and integration. |

Use the public `engine` module in clients. The other modules are internal
implementation details.

## Data model

A game state is represented as:

```prolog
game(Seat, Hand, Plays)
```

- `Seat` is the current player's number, from `0` to `3`. Partners are seats
  `0` and `2`, and seats `1` and `3`.
- `Hand` is a list of the current player's tiles. A tile is `t(A, B)`, where
  each pip is an integer from `0` to `6`. The engine normalizes pip order, so
  `t(5, 2)` and `t(2, 5)` represent the same tile. A hand cannot contain a
  duplicate tile.
- `Plays` is the complete history, oldest first. A placement is
  `played(Seat, Tile, Side)` where `Side` is `left` or `right`; a pass is
  `passed(Seat)`. The side on the first placement is ignored.

The board is derived from `Plays`. It is either `empty` or has two open ends
`ends(Left, Right)`. A move is `move(Tile, Side)` or `pass`.

The engine assumes it is already the specified player's turn and does not
enforce turn order or opening rules. It validates the game state and rejects
malformed or inconsistent input with a Prolog exception.

## Public API

`legal_moves(+Game, -Moves)` returns a sorted list of legal moves, with tile
pips normalized. If both board ends have the same value, equivalent moves
are listed once. On an empty board, every tile in the hand is legal with side
`left`. If no tile fits (or the hand is empty), the result is `[pass]`.

```prolog
?- use_module(engine).
?- legal_moves(game(0, [t(6, 2), t(1, 1)], []), Moves).
Moves = [move(t(1, 1), left), move(t(2, 6), left)].
```

`choose_move(+Game, +Options, -Move)` chooses one of the legal moves. Its
optional `strategy(Name)` setting selects the highest level of a strategy
cascade; lower levels are used to break ties or decide when a higher level
has no preference. The default is `first`.

| Strategy | Preference |
| --- | --- |
| `first` | Selects the first move in the sorted legal-move list. |
| `heavy` | Prefers the tile with the highest pip total. |
| `double` | Prefers doubles. |
| `partner` | Prefers moves that keep the partner's still-open exposed ends visible. |
| `block` | Prefers moves that leave both ends at values the next player is known to lack from earlier passes. |

The cascade runs from the selected level down to `first`. A level with no
matching move leaves the candidates unchanged, and `first` always selects
one move. For example, `strategy(block)` tries `block`, then `partner`,
`double`, `heavy`, and finally `first`. The bot is deterministic and always
returns a move from `legal_moves/2`. Unknown strategy names raise a
`domain_error(strategy, Name)` exception.

```prolog
?- choose_move(game(0, [t(6, 2), t(1, 1)], []),
               [strategy(heavy)], Move).
Move = move(t(2, 6), left).
```

## Tests

Run the complete test suite from the project root with SWI-Prolog:

```sh
swipl -g "load_files(['tests/test_tile.pl', 'tests/test_board.pl', 'tests/test_rules.pl', 'tests/test_history.pl', 'tests/test_strategy.pl', 'tests/test_integration.pl']), run_tests, halt"
```
