:- use_module('../engine_board').
:- use_module(library(plunit)).

:- begin_tests(board_ends).

test(empty_history) :-
    board_ends([], E),
    E == empty.
test(only_passes_keeps_empty) :-
    board_ends([passed(0), passed(1)], E),
    E == empty.
test(first_tile) :-
    board_ends([played(0, t(3, 5), left)], E),
    E == ends(3, 5).
test(first_tile_is_normalized) :-
    board_ends([played(0, t(5, 3), right)], E),
    E == ends(3, 5).
test(first_tile_double) :-
    board_ends([played(0, t(6, 6), left)], E),
    E == ends(6, 6).
test(play_on_right) :-
    board_ends([played(0, t(3, 5), left),
                played(1, t(5, 6), right)], E),
    E == ends(3, 6).
test(play_on_left) :-
    board_ends([played(0, t(3, 5), left),
                played(1, t(1, 3), left)], E),
    E == ends(1, 5).
test(tile_given_in_reverse_order) :-
    board_ends([played(0, t(3, 5), left),
                played(1, t(6, 5), right)], E),
    E == ends(3, 6).
test(double_keeps_the_end) :-
    board_ends([played(0, t(3, 5), left),
                played(1, t(5, 5), right)], E),
    E == ends(3, 5).
test(passes_in_between_are_ignored) :-
    board_ends([played(0, t(3, 5), left),
                passed(1),
                played(2, t(5, 6), right),
                passed(3)], E),
    E == ends(3, 6).
test(longer_history) :-
    board_ends([played(0, t(3, 5), left),
                played(1, t(5, 6), right),
                played(2, t(1, 3), left),
                played(3, t(6, 6), right)], E),
    E == ends(1, 6).

test(tile_does_not_fit, throws(error(domain_error(fitting_tile, t(2, 4)-3), _))) :-
    board_ends([played(0, t(3, 5), left),
                played(1, t(2, 4), left)], _).
test(invalid_side, throws(error(type_error(oneof([left, right]), up), _))) :-
    board_ends([played(0, t(3, 5), left),
                played(1, t(5, 6), up)], _).
test(unknown_play, throws(error(domain_error(play, jump(1)), _))) :-
    board_ends([jump(1)], _).
test(invalid_tile_in_history, throws(error(domain_error(pip, 9), _))) :-
    board_ends([played(0, t(9, 1), left)], _).
test(plays_not_a_list, throws(error(type_error(list, foo), _))) :-
    board_ends(foo, _).

:- end_tests(board_ends).