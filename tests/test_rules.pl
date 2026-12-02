:- use_module('../engine').
:- use_module(library(plunit)).

:- begin_tests(legal_moves).

test(project_loads_and_answers) :-
    legal_moves(game(0, [], []), Moves),
    Moves == [pass].

:- end_tests(legal_moves).