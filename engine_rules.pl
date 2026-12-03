:- module(engine_rules, [
    legal_moves/2,
    choose_move/3
]).

:- use_module(library(lists)).
:- use_module(engine_board).
:- use_module(engine_tile).

/** <module> Game rules and bot logic of the domino engine

Internal module: clients must use the `engine` module instead.
*/

%!  legal_moves(+Game, -Moves) is det.
%
%   Moves is the list of legal moves for the player.
%
%   Work in progress (step 4):
%     * On an empty board every tile of the hand is a candidate,
%       offered only with side `left`.
%     * Moves are in hand order, `left` before `right`, with no
%       collapsing or sorting yet (step 5).
%     * When there is no candidate, Moves is [pass].
legal_moves(game(_Seat, Hand, Plays), Moves) :-
    board_ends(Plays, Ends),
    findall(Move, candidate_move(Ends, Hand, Move), Candidates),
    (   Candidates == []
    ->  Moves = [pass]
    ;   Moves = Candidates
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
    (   Side = left,  End = Left
    ;   Side = right, End = Right
    ),
    fits(Tile, End).

%!  fits(+Tile, +End) is semidet.
%
%   True if Tile has a pip equal to End.
fits(Tile, End) :-
    other_end(Tile, End, _).

%!  choose_move(+Game, +Options, -Move) is det.
%
%   Placeholder: always passes. Implemented after legal_moves/2.
choose_move(_Game, _Options, pass).