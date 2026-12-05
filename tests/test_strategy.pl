:- use_module('../engine').
:- use_module(library(plunit)).
:- use_module(library(lists)).

:- begin_tests(choose_move_first).

% Legal moves for this game: [move(t(3,4),left), move(t(5,6),right)]

test(default_strategy_is_first) :-
    choose_move(game(0, [t(5, 6), t(3, 4)], [played(1, t(3, 5), left)]), [], M),
    M == move(t(3, 4), left).
test(explicit_first) :-
    choose_move(game(0, [t(5, 6), t(3, 4)], [played(1, t(3, 5), left)]),
                [strategy(first)], M),
    M == move(t(3, 4), left).
test(empty_board_picks_first_sorted) :-
    choose_move(game(0, [t(6, 6), t(1, 2)], []), [], M),
    M == move(t(1, 2), left).
test(pass_when_nothing_fits) :-
    choose_move(game(0, [t(1, 2)], [played(1, t(3, 5), left)]), [], M),
    M == pass.
test(pass_with_every_strategy) :-
    forall(member(S, [first, heavy, double, partner, block]),
           ( choose_move(game(0, [t(1, 2)], [played(1, t(3, 5), left)]),
                         [strategy(S)], M),
             M == pass )).
test(move_is_always_legal) :-
    Game = game(0, [t(3, 4), t(5, 6), t(3, 5), t(0, 0)],
                [played(1, t(3, 5), left)]),
    legal_moves(Game, Moves),
    forall(member(S, [first, heavy, double, partner, block]),
           ( choose_move(Game, [strategy(S)], M),
             memberchk(M, Moves) )).
test(unknown_options_are_ignored) :-
    choose_move(game(0, [t(5, 6), t(3, 4)], [played(1, t(3, 5), left)]),
                [color(red), speed(3)], M),
    M == move(t(3, 4), left).
test(first_strategy_option_wins) :-
    choose_move(game(0, [t(5, 6), t(3, 4)], [played(1, t(3, 5), left)]),
                [strategy(first), strategy(nonsense)], M),
    M == move(t(3, 4), left).
test(deterministic) :-
    Game = game(1, [t(5, 6), t(3, 4), t(3, 5)], [played(0, t(3, 5), left)]),
    choose_move(Game, [], A),
    choose_move(Game, [], B),
    A == B.

:- end_tests(choose_move_first).

:- begin_tests(choose_move_validation).

test(unknown_strategy, throws(error(domain_error(strategy, foo), _))) :-
    choose_move(game(0, [t(1, 2)], []), [strategy(foo)], _).
test(unknown_strategy_even_when_only_pass,
     throws(error(domain_error(strategy, foo), _))) :-
    choose_move(game(0, [], []), [strategy(foo)], _).
test(strategy_not_a_name, throws(error(domain_error(strategy, 3), _))) :-
    choose_move(game(0, [t(1, 2)], []), [strategy(3)], _).
test(strategy_unbound, throws(error(instantiation_error, _))) :-
    choose_move(game(0, [t(1, 2)], []), [strategy(_)], _).
test(options_not_a_list, throws(error(type_error(list, foo), _))) :-
    choose_move(game(0, [t(1, 2)], []), foo, _).
test(options_are_checked_before_game,
     throws(error(domain_error(strategy, bar), _))) :-
    choose_move(foo, [strategy(bar)], _).
test(invalid_game_is_reported, throws(error(type_error(game, foo), _))) :-
    choose_move(foo, [], _).

:- end_tests(choose_move_validation).

:- begin_tests(choose_move_heavy).

% Board t(3,5): ends are 3 and 5.

test(picks_the_heaviest_tile) :-
    % legal: t(3,4) left (7 pips), t(5,6) right (11 pips)
    choose_move(game(0, [t(5, 6), t(3, 4)], [played(1, t(3, 5), left)]),
                [strategy(heavy)], M),
    M == move(t(5, 6), right).
test(tie_is_decided_by_first) :-
    % legal sorted: t(2,5) right (7), t(3,4) left (7)
    choose_move(game(0, [t(3, 4), t(5, 2)], [played(1, t(3, 5), left)]),
                [strategy(heavy)], M),
    M == move(t(2, 5), right).
test(works_on_empty_board) :-
    choose_move(game(0, [t(1, 2), t(6, 6), t(0, 6)], []),
                [strategy(heavy)], M),
    M == move(t(6, 6), left).
test(tile_that_fits_both_sides_keeps_both) :-
    % t(3,5) (8 pips) fits left and right; first decides: left
    choose_move(game(0, [t(3, 5), t(0, 3)], [played(1, t(3, 5), left)]),
                [strategy(heavy)], M),
    M == move(t(3, 5), left).

:- end_tests(choose_move_heavy).

:- begin_tests(choose_move_cascade).

test(active_levels_of_first) :-
    engine_strategy:active_levels(first, L),
    L == [first].
test(active_levels_of_heavy) :-
    engine_strategy:active_levels(heavy, L),
    L == [heavy, first].
test(active_levels_of_block) :-
    engine_strategy:active_levels(block, L),
    L == [block, partner, double, heavy, first].
test(levels_without_opinion_fall_back_to_heavy) :-
    % No doubles, no partner play and no passes: double, partner and
    % block have nothing to say, so the decision falls down to heavy.
    forall(member(S, [double, partner, block]),
           ( choose_move(game(0, [t(5, 6), t(3, 4)],
                              [played(1, t(3, 5), left)]),
                         [strategy(S)], M),
             M == move(t(5, 6), right) )).

:- end_tests(choose_move_cascade).