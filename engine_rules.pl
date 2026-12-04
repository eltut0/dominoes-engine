:- module(engine_rules, [
    legal_moves/2,
    choose_move/3
]).

:- use_module(library(lists)).
:- use_module(engine_input).
:- use_module(engine_board).
:- use_module(engine_tile).
:- use_module(engine_strategy).

/** <module> Game rules and bot logic of the domino engine

Internal module: clients must use the `engine` module instead.
*/

%!  legal_moves(+Game, -Moves) is det.
%
%   Moves is the list of legal moves for the player.
%
%     * Sorted (standard order of terms) and free of duplicates.
%     * Equivalent moves are collapsed: if both board ends carry the
%       same value, a tile that fits is offered only as `left`.
%     * On an empty board every tile of the hand is offered, only
%       with side `left`.
%     * Never empty: when no tile fits, Moves is [pass].
%
%   Raises an exception if Game is malformed (see validate_game/1 and
%   board_ends/2).
legal_moves(Game, Moves) :-
    validate_game(Game),
    Game = game(_Seat, Hand, Plays),
    board_ends(Plays, Ends),
    findall(Move, candidate_move(Ends, Hand, Move), Candidates),
    sort(Candidates, Sorted),
    (   Sorted == []
    ->  Moves = [pass]
    ;   Moves = Sorted
    ).

%!  candidate_move(+Ends, +Hand, -Move) is nondet.
%
%   Move is a `move(Tile, Side)` that fits the board. Backtracking
%   enumerates every tile of the hand and every side.
%   The tile in the move is normalized (A =< B).
%
%   On an empty board there are no ends to match: every tile is
%   legal, and since the side of the first play is irrelevant, only
%   `left` is offered.
candidate_move(empty, Hand, move(Tile, left)) :-
    member(RawTile, Hand),
    normalize_tile(RawTile, Tile).
candidate_move(ends(Left, Right), Hand, move(Tile, Side)) :-
    member(RawTile, Hand),
    normalize_tile(RawTile, Tile),
    side_end(Left, Right, Side, End),
    fits(Tile, End).

%!  side_end(+Left, +Right, ?Side, -End) is nondet.
%
%   End is the board end value that corresponds to Side.
%   When both ends carry the same value, `right` is equivalent to
%   `left` and is not offered.
side_end(Left, _Right, left, Left).
side_end(Left, Right, right, Right) :-
    Left =\= Right.

%!  fits(+Tile, +End) is semidet.
%
%   True if Tile has a pip equal to End.
fits(Tile, End) :-
    other_end(Tile, End, _).

%!  choose_move(+Game, +Options, -Move) is det.
%
%   Move is the move the bot picks from legal_moves/2.
%
%   Steps, in this order:
%     1. Options are validated (so a bad strategy name is reported
%        even if the only move is `pass`).
%     2. The legal moves are computed (this validates Game).
%     3. The strategy chooses one of them.
%
%   Raises: see strategy_option/2 and legal_moves/2.
choose_move(Game, Options, Move) :-
    strategy_option(Options, Strategy),
    legal_moves(Game, Moves),
    select_move(Strategy, Game, Moves, Move).