:- module(engine_history, [
    timeline/2,           % +Plays, -Timeline
    partner_seat/2,       % +Seat, -Partner
    next_seat/2,          % +Seat, -Next
    partner_open_ends/3,  % +Seat, +Timeline, -Open
    missing_values/3      % +Seat, +Timeline, -Values
]).

:- use_module(library(error)).
:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(engine_board).
:- use_module(engine_tile).

/** <module> History queries of the domino engine

The history (Plays) is turned once into a TIMELINE: one event per play,
annotated with the board before and after it. The questions that the
strategies ask are then answered over that timeline.

    turn(Seat, Action, EndsBefore, EndsAfter)

  * Action is `played(Tile, Side)` (Tile normalized) or `passed`.
  * EndsBefore and EndsAfter are `empty` or `ends(Left, Right)`.
  * For a pass both are equal.
  * The order is the one of Plays (oldest first).

The only rule about how a play changes the board lives in
engine_board:apply_play/3; this module reuses it, so the timeline and
board_ends/2 can never disagree.

Internal module: clients must use the `engine` module instead.
*/

%!  timeline(+Plays, -Timeline) is det.
%
%   Timeline has one turn/4 per element of Plays, in the same order.
%
%   Raises the same errors as engine_board:board_ends/2, plus
%   type_error(list, Plays) if Plays is not a list.
timeline(Plays, Timeline) :-
    must_be(list, Plays),
    timeline(Plays, empty, Timeline).

timeline([], _Ends, []).
timeline([Play|Plays], Before, [Turn|Turns]) :-
    apply_play(Play, Before, After),
    turn_of(Play, Before, After, Turn),
    timeline(Plays, After, Turns).

%   turn_of(+Play, +EndsBefore, +EndsAfter, -Turn)
turn_of(passed(Seat), Before, After, turn(Seat, passed, Before, After)).
turn_of(played(Seat, Tile, Side), Before, After,
        turn(Seat, played(Normalized, Side), Before, After)) :-
    normalize_tile(Tile, Normalized).

%!  partner_seat(+Seat, -Partner) is det.
%
%   Partners sit two seats apart: 0-2 and 1-3.
partner_seat(Seat, Partner) :-
    Partner is (Seat + 2) mod 4.

%!  next_seat(+Seat, -Next) is det.
%
%   Turns advance with increasing seat number: after 3 comes 0.
next_seat(Seat, Next) :-
    Next is (Seat + 1) mod 4.

%!  partner_open_ends(+Seat, +Timeline, -Open) is det.
%
%   Open lists the ends that the partner of Seat exposed with their
%   LAST play and that are still open. Each element is `Side-Value`,
%   in the order left, right.
%
%     * An end is still open if, on that same side, the board shows
%       the same value as when the partner left it. A double played on
%       top keeps the value, so the end stays open.
%     * If the partner opened the game, both ends count as exposed by
%       them (the side of the first play is ignored).
%     * Passes of the partner are ignored: only their last real play
%       counts.
%     * If the partner has not played yet, Open is [].
partner_open_ends(Seat, Timeline, Open) :-
    partner_seat(Seat, Partner),
    (   last_played_turn(Partner, Timeline, Turn)
    ->  exposed_by(Turn, Exposed),
        current_ends(Timeline, Current),
        include(still_open(Current), Exposed, Open)
    ;   Open = []
    ).

%!  last_played_turn(+Seat, +Timeline, -Turn) is semidet.
%
%   Turn is the most recent turn in which Seat played a tile.
last_played_turn(Seat, Timeline, Turn) :-
    reverse(Timeline, Newest),
    member(Turn, Newest),
    Turn = turn(Seat, played(_, _), _, _),
    !.

%!  exposed_by(+Turn, -Exposed) is det.
%
%   Exposed is the list of `Side-Value` ends that a play left showing.
exposed_by(turn(_, played(_, Side), Before, ends(Left, Right)), Exposed) :-
    (   Before == empty
    ->  Exposed = [left-Left, right-Right]
    ;   Side == left
    ->  Exposed = [left-Left]
    ;   Exposed = [right-Right]
    ).

%!  current_ends(+Timeline, -Ends) is det.
%
%   The board after the last turn (`empty` for an empty timeline).
current_ends(Timeline, Ends) :-
    (   last(Timeline, turn(_, _, _, Last))
    ->  Ends = Last
    ;   Ends = empty
    ).

%!  still_open(+Current, +End) is semidet.
%
%   True if the board Current shows, on the side of End, its value.
still_open(ends(Left, Right), Side-Value) :-
    (   Side == left
    ->  Left =:= Value
    ;   Right =:= Value
    ).

%!  missing_values(+Seat, +Timeline, -Values) is det.
%
%   Values are the pip values that Seat is known NOT to have, deduced
%   from their passes: when a player passes, they have no tile
%   matching either end of the board at that moment.
%
%     * The knowledge is permanent: tiles are never taken back, so
%       what a pass revealed stays true for the rest of the game.
%     * Values is sorted and has no duplicates.
%     * A pass on an empty board reveals nothing (it cannot happen in a
%       valid game, since every tile is legal then).
%     * Only the passes of Seat are used. Plays are not: a player who
%       played a tile may still hold others with the same pips.
%     * If Seat never passed, Values is [].
missing_values(Seat, Timeline, Values) :-
    findall(Value, passed_value(Seat, Timeline, Value), All),
    sort(All, Values).

%!  passed_value(+Seat, +Timeline, -Value) is nondet.
%
%   Value is one of the two ends shown when Seat passed.
passed_value(Seat, Timeline, Value) :-
    member(turn(Seat, passed, ends(Left, Right), _), Timeline),
    (   Value = Left
    ;   Value = Right
    ).