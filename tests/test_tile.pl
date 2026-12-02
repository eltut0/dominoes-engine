:- use_module('../engine_tile').
:- use_module(library(plunit)).

:- begin_tests(valid_tile).

test(accepts_regular_tile) :-
    valid_tile(t(2, 5)).
test(accepts_double) :-
    valid_tile(t(6, 6)).
test(accepts_unordered_tile) :-
    valid_tile(t(5, 2)).
test(accepts_limits) :-
    valid_tile(t(0, 6)).

test(pip_too_high, throws(error(domain_error(pip, 7), _))) :-
    valid_tile(t(7, 1)).
test(pip_negative, throws(error(domain_error(pip, -1), _))) :-
    valid_tile(t(1, -1)).
test(pip_not_integer, throws(error(type_error(integer, a), _))) :-
    valid_tile(t(a, 1)).
test(not_a_tile, throws(error(type_error(tile, foo(1, 2)), _))) :-
    valid_tile(foo(1, 2)).
test(unbound_tile, throws(error(instantiation_error, _))) :-
    valid_tile(_).

:- end_tests(valid_tile).

:- begin_tests(normalize_tile).

test(already_ordered) :-
    normalize_tile(t(2, 5), T),
    T == t(2, 5).
test(reorders) :-
    normalize_tile(t(5, 2), T),
    T == t(2, 5).
test(double) :-
    normalize_tile(t(3, 3), T),
    T == t(3, 3).
test(invalid_tile, throws(error(domain_error(pip, 9), _))) :-
    normalize_tile(t(9, 2), _).

:- end_tests(normalize_tile).

:- begin_tests(other_end).

test(first_side) :-
    other_end(t(2, 5), 2, X),
    X == 5.
test(second_side) :-
    other_end(t(2, 5), 5, X),
    X == 2.
test(double_returns_same) :-
    other_end(t(4, 4), 4, X),
    X == 4.
test(works_with_unordered_tile) :-
    other_end(t(5, 2), 5, X),
    X == 2.
test(value_not_in_tile, fail) :-
    other_end(t(2, 5), 3, _).

:- end_tests(other_end).