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

:- begin_tests(choose_move_double).

% Board t(3,5): ends are 3 and 5.

test(prefers_a_double_over_a_heavier_tile) :-
    % legal: t(3,3) left (6 pips, double), t(5,6) right (11 pips)
    choose_move(game(0, [t(3, 3), t(5, 6)], [played(1, t(3, 5), left)]),
                [strategy(double)], M),
    M == move(t(3, 3), left).
test(heaviest_double_among_several) :-
    % legal: t(3,3) left, t(5,5) right, t(5,6) right.
    % double keeps t(3,3) and t(5,5); heavy picks t(5,5).
    choose_move(game(0, [t(3, 3), t(5, 5), t(5, 6)],
                     [played(1, t(3, 5), left)]),
                [strategy(double)], M),
    M == move(t(5, 5), right).
test(double_on_empty_board) :-
    % legal: t(1,2), t(2,2), t(5,6), all with left
    choose_move(game(0, [t(1, 2), t(2, 2), t(6, 5)], []),
                [strategy(double)], M),
    M == move(t(2, 2), left).
test(double_that_does_not_fit_is_ignored) :-
    % t(0,0) is not legal, so it is not a candidate: heavy decides.
    choose_move(game(0, [t(0, 0), t(5, 6), t(3, 4)],
                     [played(1, t(3, 5), left)]),
                [strategy(double)], M),
    M == move(t(5, 6), right).
test(without_doubles_falls_back_to_heavy) :-
    choose_move(game(0, [t(5, 6), t(3, 4)], [played(1, t(3, 5), left)]),
                [strategy(double)], M),
    M == move(t(5, 6), right).
test(first_ignores_doubles) :-
    % legal sorted: t(3,4) left, t(5,5) right
    choose_move(game(0, [t(5, 5), t(3, 4)], [played(1, t(3, 5), left)]),
                [strategy(first)], M),
    M == move(t(3, 4), left).
test(heavy_ignores_doubles) :-
    % legal: t(3,3) left (6), t(5,6) right (11)
    choose_move(game(0, [t(3, 3), t(5, 6)], [played(1, t(3, 5), left)]),
                [strategy(heavy)], M),
    M == move(t(5, 6), right).
test(higher_levels_fall_back_to_double) :-
    % Seat 0, partner is seat 2 and has not played; nobody has passed:
    % partner and block have no opinion, so double decides.
    forall(member(S, [partner, block]),
           ( choose_move(game(0, [t(3, 3), t(5, 6)],
                              [played(1, t(3, 5), left)]),
                         [strategy(S)], M),
             M == move(t(3, 3), left) )).
test(double_result_is_always_legal) :-
    Game = game(0, [t(3, 3), t(5, 5), t(5, 6), t(0, 0)],
                [played(1, t(3, 5), left)]),
    legal_moves(Game, Moves),
    choose_move(Game, [strategy(double)], M),
    memberchk(M, Moves).

:- end_tests(choose_move_double).

:- begin_tests(choose_move_partner).

% Shared history: seat 1 opens with t(3,5), then seat 2 (the partner of
% seat 0) plays t(5,6) on the right. Ends are 3 and 6, and the partner
% exposed the 6.
partner_history([played(1, t(3, 5), left),
                 played(2, t(5, 6), right)]).

test(avoids_covering_the_partner_end) :-
    % legal: t(1,6) right (covers the 6), t(3,4) left (keeps the 6).
    partner_history(P),
    Game = game(0, [t(6, 1), t(3, 4), t(0, 0)], P),
    choose_move(Game, [strategy(partner)], M),
    M == move(t(3, 4), left),
    % Without partner the tie in weight is decided by first.
    choose_move(Game, [strategy(heavy)], H),
    H == move(t(1, 6), right).
test(all_moves_cover_means_no_opinion) :-
    % Both legal moves are on the right end: no opinion, heavy decides.
    partner_history(P),
    choose_move(game(0, [t(6, 1), t(6, 2)], P), [strategy(partner)], M),
    M == move(t(2, 6), right).
test(partner_spares_then_double_decides) :-
    % legal: t(1,6) right (covers), t(3,3) left, t(3,4) left.
    % partner keeps the last two, double picks t(3,3).
    partner_history(P),
    Game = game(0, [t(3, 3), t(3, 4), t(6, 1)], P),
    choose_move(Game, [strategy(partner)], M),
    M == move(t(3, 3), left),
    choose_move(Game, [strategy(heavy)], H),
    H == move(t(1, 6), right).
test(double_on_the_partner_end_is_spared) :-
    % t(6,6) on the right keeps the 6 showing; t(1,6) would hide it.
    partner_history(P),
    Game = game(0, [t(6, 6), t(6, 1)], P),
    choose_move(Game, [strategy(partner)], M),
    M == move(t(6, 6), right),
    choose_move(Game, [strategy(first)], F),
    F == move(t(1, 6), right).
test(partner_opening_only_doubles_spare) :-
    % The partner opened: both ends (3 and 5) are theirs. Only the
    % double on the 3 keeps both showing.
    Game = game(0, [t(3, 3), t(5, 6), t(3, 4)], [played(2, t(3, 5), left)]),
    choose_move(Game, [strategy(partner)], M),
    M == move(t(3, 3), left),
    choose_move(Game, [strategy(heavy)], H),
    H == move(t(5, 6), right).
test(partner_that_only_passed_gives_no_opinion) :-
    % Nothing to protect: heavy decides (first would pick t(3,4)).
    Game = game(0, [t(5, 6), t(3, 4)],
                [played(1, t(3, 5), left), passed(2)]),
    choose_move(Game, [strategy(partner)], M),
    M == move(t(5, 6), right).
test(covered_partner_end_is_not_protected) :-
    % Seat 3 covered the partner's 6: the ends are 3 and 2 now, so
    % there is nothing to protect. Heavy decides (first: t(1,2)).
    Plays = [played(1, t(3, 5), left),
             played(2, t(5, 6), right),
             played(3, t(6, 2), right)],
    choose_move(game(0, [t(3, 4), t(2, 1)], Plays), [strategy(partner)], M),
    M == move(t(3, 4), left).
test(equal_ends_keep_the_value_open) :-
    % Ends end up as 4 and 4 after the partner's last play. Whatever
    % end is covered, a 4 keeps showing: no move is penalized, so the
    % cascade falls down to heavy.
    Plays = [played(1, t(1, 2), left),
             played(2, t(2, 4), right),
             played(3, t(0, 1), left),
             played(0, t(0, 5), left),
             passed(1),
             played(2, t(4, 5), left),
             passed(3)],
    choose_move(game(0, [t(4, 6), t(4, 3)], Plays), [strategy(partner)], M),
    M == move(t(4, 6), left).
test(block_falls_back_to_partner) :-
    % The next player (seat 1) never passed, so block has no opinion
    % and partner decides.
    partner_history(P),
    choose_move(game(0, [t(6, 1), t(3, 4), t(0, 0)], P),
                [strategy(block)], M),
    M == move(t(3, 4), left).

:- end_tests(choose_move_partner).

:- begin_tests(choose_move_block).

% History 1: seat 0 opens t(2,4), seat 1 passes (so seat 1 has no 2 and
% no 4), seat 2 plays t(1,4) on the right and seat 3 passes.
% Ends: 2 and 1. Seat 0 is about to play.
single_blocker_history([played(0, t(2, 4), left),
                        passed(1),
                        played(2, t(4, 1), right),
                        passed(3)]).

% History 2: seat 1 passed twice, on ends 2-4 and on ends 6-5, so it
% lacks 2, 4, 5 and 6. The partner (seat 2) last played t(2,6) on the
% left and exposed the 6. Ends: 6 and 5. Seat 0 is about to play.
several_blockers_history([played(0, t(2, 4), left),
                          passed(1),
                          played(2, t(2, 6), left),
                          passed(3),
                          played(0, t(4, 5), right),
                          passed(1),
                          passed(2),
                          passed(3)]).

test(single_blocking_move_wins) :-
    % legal: t(1,2) left, t(1,2) right, t(1,5) right, t(2,6) left.
    % Only t(1,2) on the right leaves the ends 2-2, both missing in
    % seat 1. The other levels pick something else.
    single_blocker_history(P),
    Game = game(0, [t(1, 2), t(1, 5), t(2, 6), t(0, 0)], P),
    choose_move(Game, [strategy(block)], B),
    B == move(t(1, 2), right),
    choose_move(Game, [strategy(first)], F),
    F == move(t(1, 2), left),
    choose_move(Game, [strategy(partner)], Pa),
    Pa == move(t(2, 6), left),
    choose_move(Game, [strategy(heavy)], H),
    H == move(t(2, 6), left).
test(several_blockers_partner_decides) :-
    % Blocking moves: t(2,5) right and t(4,6) left. The second one
    % covers the partner's 6, so partner keeps t(2,5) right.
    several_blockers_history(P),
    Game = game(0, [t(4, 6), t(2, 5), t(1, 5), t(0, 6), t(3, 5)], P),
    choose_move(Game, [strategy(block)], M),
    M == move(t(2, 5), right).
test(cascade_levels_on_the_same_hand) :-
    % The same game gives a different answer at almost every level.
    several_blockers_history(P),
    Game = game(0, [t(4, 6), t(2, 5), t(1, 5), t(0, 6), t(3, 5)], P),
    choose_move(Game, [strategy(first)], F),
    choose_move(Game, [strategy(heavy)], H),
    choose_move(Game, [strategy(double)], D),
    choose_move(Game, [strategy(partner)], Pa),
    choose_move(Game, [strategy(block)], B),
    [F, H, D, Pa, B] == [move(t(0, 6), left),
                         move(t(4, 6), left),
                         move(t(4, 6), left),
                         move(t(3, 5), right),
                         move(t(2, 5), right)].
test(no_blocking_move_falls_back_to_partner) :-
    % Seat 1 lacks 2, 4, 5 and 6, but no move leaves both ends in that
    % set. block has no opinion and the full list goes down to partner,
    % which spares the 6 on the left.
    several_blockers_history(P),
    Game = game(0, [t(3, 6), t(1, 5), t(0, 5)], P),
    choose_move(Game, [strategy(block)], M),
    M == move(t(1, 5), right),
    choose_move(Game, [strategy(heavy)], H),
    H == move(t(3, 6), left).
test(passes_of_other_players_are_not_used) :-
    % Seats 2 and 3 passed, but the next player (seat 1) never did.
    % Using seat 2's passes would make t(1,2) on the right block.
    Plays = [played(0, t(2, 4), left),
             played(1, t(4, 1), right),
             passed(2),
             passed(3)],
    choose_move(game(0, [t(1, 2), t(2, 6)], Plays), [strategy(block)], M),
    M == move(t(2, 6), left).
test(blockers_fall_through_double_and_heavy) :-
    % Seat 1 lacks 2 and 4. Blocking moves: t(2,2) left and t(4,4)
    % right (both doubles). The partner has no opinion, double keeps
    % both and heavy picks t(4,4).
    Plays = [played(0, t(2, 4), left),
             passed(1),
             passed(2),
             passed(3)],
    Game = game(0, [t(2, 2), t(4, 4), t(2, 6), t(4, 5)], Plays),
    choose_move(Game, [strategy(block)], B),
    B == move(t(4, 4), right),
    choose_move(Game, [strategy(heavy)], H),
    H == move(t(4, 5), right).
test(block_outranks_partner_and_next_seat_wraps) :-
    % Seat 3 plays; the next player is seat 0, who passed on ends 2-5.
    % The only blocking move, t(5,6) left, covers the partner's 6, but
    % block is above partner: it is not discarded.
    Plays = [played(1, t(2, 4), left),
             played(2, t(4, 1), right),
             played(3, t(1, 5), right),
             passed(0),
             played(1, t(2, 6), left),
             passed(2)],
    Game = game(3, [t(5, 6), t(0, 6), t(3, 5)], Plays),
    choose_move(Game, [strategy(block)], B),
    B == move(t(5, 6), left),
    choose_move(Game, [strategy(partner)], Pa),
    Pa == move(t(5, 6), right).
test(block_result_is_always_legal) :-
    several_blockers_history(P),
    Game = game(0, [t(4, 6), t(2, 5), t(1, 5), t(0, 6), t(3, 5)], P),
    legal_moves(Game, Moves),
    choose_move(Game, [strategy(block)], M),
    memberchk(M, Moves).

:- end_tests(choose_move_block).