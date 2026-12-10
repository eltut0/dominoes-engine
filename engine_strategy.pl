:- module(engine_strategy, [
    strategy_option/2,   % +Options, -Strategy
    select_move/4        % +Strategy, +Game, +Moves, -Move
]).

:- use_module(library(error)).
:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(pairs)).
:- use_module(engine_board).
:- use_module(engine_history).

/** <module> Bot strategies of the domino engine

Picks one move out of the legal moves. This module never decides what
is legal: it receives the list produced by legal_moves/2 and chooses
from it, so it can never produce an illegal move.

Strategies, from simplest to most sophisticated (level = position):

    first, heavy, double, partner, block

## Cascade

`strategy(Name)` selects the TOP of a cascade that includes every
strategy of lower level. The active strategies run from the highest
level down to `first`. Each one is a filter over the candidates:

  * If at least one candidate fits its criterion, only those stay.
  * If none fits (or the criterion does not apply), it has no opinion
    and keeps all candidates unchanged.

`first` is always the last filter and keeps exactly one move, so the
cascade always ends with a single move.

Internal module: clients must use the `engine` module instead.
*/

%!  strategy_levels(-Names) is det.
%
%   The known strategies, ordered from level 1 to level 5.
strategy_levels([first, heavy, double, partner, block]).

%!  strategy_option(+Options, -Strategy) is det.
%
%   Strategy is the name given by `strategy(Name)` in Options, or
%   `first` if there is none.
%
%     * Other options are ignored.
%     * If `strategy/1` appears more than once, the first one wins.
%
%   Raises:
%     * type_error(list, Options) if Options is not a list.
%     * instantiation_error if the name is unbound.
%     * domain_error(strategy, Name) if the name is unknown.
strategy_option(Options, Strategy) :-
    must_be(list, Options),
    (   memberchk(strategy(Name), Options)
    ->  valid_strategy(Name),
        Strategy = Name
    ;   Strategy = first
    ).

%!  valid_strategy(+Name) is det.
valid_strategy(Name) :-
    must_be(nonvar, Name),
    strategy_levels(Levels),
    (   memberchk(Name, Levels)
    ->  true
    ;   domain_error(strategy, Name)
    ).

%!  select_move(+Strategy, +Game, +Moves, -Move) is det.
%
%   Move is the move chosen from Moves (the result of legal_moves/2,
%   never empty) by running the cascade that starts at Strategy.
%
%   If Moves is `[pass]`, Move is `pass` whatever the strategy.
%   Game must already be valid (legal_moves/2 checks it).
select_move(Strategy, Game, Moves, Move) :-
    (   Moves == [pass]
    ->  Move = pass
    ;   active_levels(Strategy, Levels),
        foldl(apply_level(Game), Levels, Moves, [Move])
    ).

%!  active_levels(+Strategy, -Active) is det.
%
%   Active are the strategies the cascade runs, highest level first,
%   ending with `first`.
%
%   Example: active_levels(heavy, L) gives L = [heavy, first].
active_levels(Strategy, Active) :-
    strategy_levels(All),
    append(Below, [Strategy|_], All),
    !,
    append(Below, [Strategy], UpTo),
    reverse(UpTo, Active).

%!  apply_level(+Game, +Level, +Candidates, -Kept) is det.
%
%   Runs one filter of the cascade (argument order required by foldl/4).
%   If the filter finds no fit, it has no opinion: Kept = Candidates.
apply_level(Game, Level, Candidates, Kept) :-
    level_filter(Level, Game, Candidates, Fits),
    (   Fits == []
    ->  Kept = Candidates
    ;   Kept = Fits
    ).

%!  level_filter(+Level, +Game, +Candidates, -Fits) is det.
%
%   Fits are the candidates that fit the criterion of Level, or []
%   when none does or the criterion does not apply.
%
%   One clause per level, selected by the first argument, so that no
%   choicepoint is left behind.

% Level 1: the first candidate. Always decides.
level_filter(first, _Game, [Move|_], [Move]).

% Level 2: the tile with the most pips.
level_filter(heavy, _Game, Moves, Heaviest) :-
    heaviest_moves(Moves, Heaviest).

% Level 3: doubles.
level_filter(double, _Game, Moves, Doubles) :-
    include(is_double_move, Moves, Doubles).

% Level 4: moves that keep the partner's exposed ends showing.
level_filter(partner, Game, Moves, Spared) :-
    partner_spared_moves(Game, Moves, Spared).

% Level 5: moves that leave the next player without a possible play.
level_filter(block, Game, Moves, Blocking) :-
    blocking_moves(Game, Moves, Blocking).

%!  heaviest_moves(+Moves, -Heaviest) is det.
%
%   Heaviest are the moves whose tile has the highest pip count (A+B).
%   Ties are all kept. Both sides of the same tile are kept too.
heaviest_moves(Moves, Heaviest) :-
    maplist(move_weight, Moves, Weights),
    max_list(Weights, Max),
    include(has_weight(Max), Moves, Heaviest).

%!  move_weight(+Move, -Weight) is det.
move_weight(move(t(A, B), _Side), Weight) :-
    Weight is A + B.

%!  has_weight(+Weight, +Move) is semidet.
has_weight(Weight, Move) :-
    move_weight(Move, W),
    W =:= Weight.

%!  is_double_move(+Move) is semidet.
%
%   True if the tile of Move is a double, such as t(4,4).
is_double_move(move(t(A, A), _Side)).

%!  partner_spared_moves(+Game, +Moves, -Spared) is det.
%
%   Spared are the moves after which every value that the partner
%   exposed with their last play (and that is still open) keeps
%   showing at some end of the board.
%
%   Spared is [] (no opinion) when there is nothing to protect: the
%   partner has not played, only passed, or their end was covered.
%   It can also be [] when every move covers the partner's end.
partner_spared_moves(game(Seat, _Hand, Plays), Moves, Spared) :-
    timeline(Plays, Timeline),
    partner_open_ends(Seat, Timeline, Open),
    pairs_values(Open, Values),
    (   Values == []
    ->  Spared = []
    ;   board_ends(Plays, Ends),
        include(spares_values(Seat, Ends, Values), Moves, Spared)
    ).

%!  spares_values(+Seat, +Ends, +Values, +Move) is semidet.
%
%   True if, after Move is played on a board showing Ends, every pip
%   value in Values is still showing at some end.
spares_values(Seat, Ends, Values, move(Tile, Side)) :-
    apply_play(played(Seat, Tile, Side), Ends, After),
    forall(member(Value, Values), shows_value(After, Value)).

%!  shows_value(+Ends, +Value) is semidet.
shows_value(ends(Left, Right), Value) :-
    (   Value =:= Left
    ->  true
    ;   Value =:= Right
    ).

%!  blocking_moves(+Game, +Moves, -Blocking) is det.
%
%   Blocking are the moves after which BOTH board ends show values
%   that the next player is known not to have (deduced from their
%   earlier passes), so they are forced to pass.
%
%   Blocking is [] (no opinion) when the next player has never passed
%   (nothing is known about their hand) or when no move blocks.
blocking_moves(game(Seat, _Hand, Plays), Moves, Blocking) :-
    timeline(Plays, Timeline),
    next_seat(Seat, Next),
    missing_values(Next, Timeline, Missing),
    (   Missing == []
    ->  Blocking = []
    ;   board_ends(Plays, Ends),
        include(blocks_next(Seat, Ends, Missing), Moves, Blocking)
    ).

%!  blocks_next(+Seat, +Ends, +Missing, +Move) is semidet.
%
%   True if, after Move is played on a board showing Ends, both ends
%   show a value in Missing.
blocks_next(Seat, Ends, Missing, move(Tile, Side)) :-
    apply_play(played(Seat, Tile, Side), Ends, After),
    After = ends(Left, Right),
    memberchk(Left, Missing),
    memberchk(Right, Missing).