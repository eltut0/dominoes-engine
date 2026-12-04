:- use_module('../engine').
:- use_module(library(plunit)).

:- begin_tests(legal_moves).

test(project_loads_and_answers) :-
    legal_moves(game(0, [], []), Moves),
    Moves == [pass].

:- end_tests(legal_moves).

:- begin_tests(legal_moves_non_empty_board).

test(fits_left_only) :-
    legal_moves(game(0, [t(3, 6), t(1, 2)], [played(1, t(3, 5), left)]), M),
    M == [move(t(3, 6), left)].
test(fits_right_only) :-
    legal_moves(game(0, [t(5, 6)], [played(1, t(3, 5), left)]), M),
    M == [move(t(5, 6), right)].
test(fits_both_sides) :-
    legal_moves(game(0, [t(3, 5)], [played(1, t(3, 5), left)]), M),
    M == [move(t(3, 5), left), move(t(3, 5), right)].
test(sorted_not_in_hand_order) :-
    legal_moves(game(0, [t(5, 6), t(3, 4)], [played(1, t(3, 5), left)]), M),
    M == [move(t(3, 4), left), move(t(5, 6), right)].
test(tile_in_move_is_normalized) :-
    legal_moves(game(0, [t(6, 3)], [played(1, t(3, 5), left)]), M),
    M == [move(t(3, 6), left)].
test(double_fits_one_end) :-
    legal_moves(game(0, [t(5, 5)], [played(1, t(3, 5), left)]), M),
    M == [move(t(5, 5), right)].
test(nothing_fits_means_pass) :-
    legal_moves(game(0, [t(1, 2)], [played(1, t(3, 5), left)]), M),
    M == [pass].
test(empty_hand_means_pass) :-
    legal_moves(game(0, [], [played(1, t(3, 5), left)]), M),
    M == [pass].
test(uses_ends_after_several_plays) :-
    Plays = [played(0, t(3, 5), left),
             played(1, t(5, 6), right),
             played(2, t(1, 3), left)],
    legal_moves(game(3, [t(1, 4), t(6, 2), t(0, 0)], Plays), M),
    M == [move(t(1, 4), left), move(t(2, 6), right)].

:- end_tests(legal_moves_non_empty_board).

:- begin_tests(legal_moves_empty_board).

test(every_tile_is_legal_and_sorted) :-
    legal_moves(game(0, [t(1, 2), t(3, 3), t(0, 6)], []), M),
    M == [move(t(0, 6), left), move(t(1, 2), left), move(t(3, 3), left)].
test(only_left_is_offered) :-
    legal_moves(game(0, [t(4, 5)], []), M),
    M == [move(t(4, 5), left)].
test(tile_is_normalized) :-
    legal_moves(game(0, [t(6, 2)], []), M),
    M == [move(t(2, 6), left)].
test(only_passes_in_history_is_still_empty) :-
    legal_moves(game(1, [t(2, 2)], [passed(0)]), M),
    M == [move(t(2, 2), left)].
test(empty_hand_and_empty_board_means_pass) :-
    legal_moves(game(0, [], []), M),
    M == [pass].

:- end_tests(legal_moves_empty_board).

:- begin_tests(legal_moves_finishing).

% Board with a single double t(4,4): both ends are 4.

test(equal_ends_offer_only_left) :-
    legal_moves(game(1, [t(4, 6)], [played(0, t(4, 4), left)]), M),
    M == [move(t(4, 6), left)].
test(equal_ends_with_double_in_hand) :-
    legal_moves(game(1, [t(4, 4)], [played(0, t(4, 4), left)]), M),
    M == [move(t(4, 4), left)].
test(equal_ends_nothing_fits_means_pass) :-
    legal_moves(game(1, [t(1, 2)], [played(0, t(4, 4), left)]), M),
    M == [pass].
test(equal_ends_after_longer_play) :-
    Plays = [played(0, t(3, 5), left),
             played(1, t(5, 6), right),
             played(2, t(3, 6), left)],
    % ends are 6 and 6
    legal_moves(game(3, [t(6, 1), t(2, 2)], Plays), M),
    M == [move(t(1, 6), left)].
test(mixed_hand_is_sorted) :-
    legal_moves(game(0, [t(5, 6), t(3, 5), t(3, 4)],
                     [played(1, t(3, 5), left)]), M),
    M == [move(t(3, 4), left),
          move(t(3, 5), left),
          move(t(3, 5), right),
          move(t(5, 6), right)].

:- end_tests(legal_moves_finishing).

:- begin_tests(legal_moves_validation).

% Game shape
test(game_is_not_a_game, throws(error(type_error(game, foo), _))) :-
    legal_moves(foo, _).
test(game_is_unbound, throws(error(instantiation_error, _))) :-
    legal_moves(_, _).

% Seat
test(seat_too_high, throws(error(domain_error(seat, 4), _))) :-
    legal_moves(game(4, [], []), _).
test(seat_negative, throws(error(domain_error(seat, -1), _))) :-
    legal_moves(game(-1, [], []), _).
test(seat_not_integer, throws(error(type_error(integer, a), _))) :-
    legal_moves(game(a, [], []), _).
test(seat_unbound, throws(error(instantiation_error, _))) :-
    legal_moves(game(_, [], []), _).

% Hand
test(hand_not_a_list, throws(error(type_error(list, foo), _))) :-
    legal_moves(game(0, foo, []), _).
test(hand_with_invalid_tile, throws(error(domain_error(pip, 7), _))) :-
    legal_moves(game(0, [t(7, 1)], []), _).
test(hand_with_non_tile, throws(error(type_error(tile, foo), _))) :-
    legal_moves(game(0, [foo], []), _).
test(duplicate_tile_exact,
     throws(error(domain_error(duplicate_tile, t(1, 2)), _))) :-
    legal_moves(game(0, [t(1, 2), t(3, 4), t(1, 2)], []), _).
test(duplicate_tile_reversed,
     throws(error(domain_error(duplicate_tile, t(1, 2)), _))) :-
    legal_moves(game(0, [t(1, 2), t(2, 1)], []), _).

% Plays
test(plays_not_a_list, throws(error(type_error(list, foo), _))) :-
    legal_moves(game(0, [], foo), _).
test(unknown_play, throws(error(domain_error(play, jump(1)), _))) :-
    legal_moves(game(0, [], [jump(1)]), _).
test(played_with_bad_seat, throws(error(domain_error(seat, 7), _))) :-
    legal_moves(game(0, [], [played(7, t(3, 5), left)]), _).
test(passed_with_bad_seat, throws(error(domain_error(seat, 9), _))) :-
    legal_moves(game(0, [], [passed(9)]), _).
test(inconsistent_history,
     throws(error(domain_error(fitting_tile, t(2, 4)-3), _))) :-
    legal_moves(game(0, [], [played(0, t(3, 5), left),
                             played(1, t(2, 4), left)]), _).
test(invalid_side,
     throws(error(type_error(oneof([left, right]), up), _))) :-
    legal_moves(game(0, [], [played(0, t(3, 5), left),
                             played(1, t(5, 6), up)]), _).

% Valid input still works
test(every_seat_is_accepted) :-
    forall(between(0, 3, S),
           ( legal_moves(game(S, [t(1, 2)], []), M),
             M == [move(t(1, 2), left)] )).

:- end_tests(legal_moves_validation).