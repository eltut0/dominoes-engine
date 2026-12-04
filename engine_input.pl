:- module(engine_input, [
    validate_game/1    % +Game
]).

:- use_module(library(error)).
:- use_module(library(apply)).
:- use_module(engine_tile).

/** <module> Input validation of the domino engine

Checks the shape of `game(Seat, Hand, Plays)`. Malformed input is a
programming error, so it raises an exception instead of failing.

What is checked here:
  * the shape of the game term, the seat, the hand and each play;
  * the seat of every play.

What is NOT checked here: tiles and sides inside Plays, and whether
the history is consistent. engine_board:board_ends/2 already does that
when it derives the board.

Internal module: clients must use the `engine` module instead.
*/

%!  validate_game(+Game) is det.
%
%   True if Game is well formed. Otherwise raises:
%
%     * instantiation_error if Game or one of its parts is unbound.
%     * type_error(game, Game) if Game is not `game(_,_,_)`.
%     * type_error(integer, Seat) if a seat is not an integer.
%     * domain_error(seat, Seat) if a seat is outside 0..3.
%     * type_error(list, X) if Hand or Plays is not a list.
%     * domain_error(duplicate_tile, Tile) if the hand has the same
%       tile twice (compared after normalizing, so t(1,2) and t(2,1)
%       are the same tile). Tile is reported normalized.
%     * domain_error(play, Play) if a play is not played/3 or passed/1.
%     * Tile errors from engine_tile (see valid_tile/1).
validate_game(Game) :-
    must_be(nonvar, Game),
    (   Game = game(Seat, Hand, Plays)
    ->  true
    ;   type_error(game, Game)
    ),
    valid_seat(Seat),
    validate_hand(Hand),
    validate_plays(Plays).

%!  valid_seat(+Seat) is det.
valid_seat(Seat) :-
    must_be(integer, Seat),
    (   between(0, 3, Seat)
    ->  true
    ;   domain_error(seat, Seat)
    ).

%!  validate_hand(+Hand) is det.
validate_hand(Hand) :-
    must_be(list, Hand),
    maplist(normalize_tile, Hand, Normalized),
    (   first_duplicate(Normalized, Tile)
    ->  domain_error(duplicate_tile, Tile)
    ;   true
    ).

%!  first_duplicate(+List, -Duplicate) is semidet.
%
%   Duplicate is the first element that appears again later in List.
first_duplicate([X|Xs], X) :-
    memberchk(X, Xs),
    !.
first_duplicate([_|Xs], Duplicate) :-
    first_duplicate(Xs, Duplicate).

%!  validate_plays(+Plays) is det.
validate_plays(Plays) :-
    must_be(list, Plays),
    maplist(validate_play, Plays).

%!  validate_play(+Play) is det.
validate_play(Play) :-
    must_be(nonvar, Play),
    (   Play = played(Seat, _Tile, _Side)
    ->  valid_seat(Seat)
    ;   Play = passed(Seat)
    ->  valid_seat(Seat)
    ;   domain_error(play, Play)
    ).