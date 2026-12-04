:- module(engine_strategy, [
    strategy_option/2,   % +Options, -Strategy
    select_move/4        % +Strategy, +Game, +Moves, -Move
]).

:- use_module(library(error)).
:- use_module(library(lists)).

/** <module> Bot strategies of the domino engine

Picks one move out of the legal moves. This module never decides what
is legal: it receives the list produced by legal_moves/2 and chooses
from it, so it can never produce an illegal move.

Strategies, from simplest to most sophisticated (level = position):

    first, heavy, double, partner, block

Work in progress (step 1): every strategy still behaves like `first`.
The cascade and the other strategies arrive in the next steps.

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
%   never empty).
%
%     * If Moves is `[pass]`, Move is `pass` whatever the strategy.
%     * Otherwise (for now) Move is the first move of Moves.
%
%   Strategy and Game are not used yet: later steps need them.
select_move(_Strategy, _Game, Moves, Move) :-
    (   Moves == [pass]
    ->  Move = pass
    ;   first_move(Moves, Move)
    ).

%!  first_move(+Moves, -Move) is det.
%
%   Level 1 strategy: the first move of the list.
first_move([Move|_], Move).