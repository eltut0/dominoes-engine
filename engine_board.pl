:- module(engine_board, [
    board_ends/2,    % +Plays, -Ends
    apply_play/3     % +Play, +EndsBefore, -EndsAfter
]).

:- use_module(library(error)).
:- use_module(library(apply)).
:- use_module(engine_tile).

/** <module> Board derivation of the domino engine

The board is never stored: it is derived from the list of plays.
Only the two open ends matter for legality, so that is all we compute.

Internal module: clients must use the `engine` module instead.
*/

%!  board_ends(+Plays, -Ends) is det.
%
%   Ends is the state of the board after all Plays (oldest first).
%
%     * `empty` if no tile has been played yet.
%     * `ends(Left, Right)` with the pip values of the open ends.
%
%   Rules:
%     * The first play sets the ends to the tile's pips, normalized
%       (Left =< Right). Its Side is ignored.
%     * Later plays replace the chosen end by the other pip of the tile.
%     * `passed(_)` does not change the board.
%
%   Raises:
%     * domain_error(play, Play) if an element is not played/3 or passed/1.
%     * type_error(oneof([left,right]), Side) if a Side is invalid.
%     * domain_error(fitting_tile, Tile-End) if a tile does not match
%       the end where it was played (the history is inconsistent).
%     * Tile errors from engine_tile (see valid_tile/1).
board_ends(Plays, Ends) :-
    must_be(list, Plays),
    foldl(apply_play, Plays, empty, Ends).

%!  apply_play(+Play, +EndsBefore, -EndsAfter) is det.
%
%   EndsAfter is the board after Play happens on a board that showed
%   EndsBefore. The argument order is the one foldl/4 requires.
%   Raises the same errors as board_ends/2.
apply_play(Play, Before, After) :-
    must_be(nonvar, Play),
    (   Play = passed(_)
    ->  After = Before
    ;   Play = played(_, Tile, Side)
    ->  place(Before, Tile, Side, After)
    ;   domain_error(play, Play)
    ).

%   place(+EndsBefore, +Tile, +Side, -EndsAfter)
place(empty, Tile, _Side, ends(Left, Right)) :-
    normalize_tile(Tile, t(Left, Right)).
place(ends(Left, Right), Tile, Side, After) :-
    must_be(oneof([left, right]), Side),
    (   Side == left
    ->  attach(Tile, Left, NewLeft),
        After = ends(NewLeft, Right)
    ;   attach(Tile, Right, NewRight),
        After = ends(Left, NewRight)
    ).

%   attach(+Tile, +End, -NewEnd)
%   Tile is placed against End; NewEnd is the value it leaves exposed.
attach(Tile, End, NewEnd) :-
    (   other_end(Tile, End, Other)
    ->  NewEnd = Other
    ;   domain_error(fitting_tile, Tile-End)
    ).