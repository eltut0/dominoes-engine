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
test(follows_hand_order) :-
    legal_moves(game(0, [t(5, 6), t(3, 4)], [played(1, t(3, 5), left)]), M),
    M == [move(t(5, 6), right), move(t(3, 4), left)].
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