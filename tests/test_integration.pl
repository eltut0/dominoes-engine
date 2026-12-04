:- use_module('../engine').
:- use_module(library(plunit)).
:- use_module(library(lists)).

:- begin_tests(integration).

% The opening move: every tile is legal, only with `left`, sorted.
test(first_move_of_the_game) :-
    legal_moves(game(0, [t(6, 6), t(1, 2)], []), M),
    M == [move(t(1, 2), left), move(t(6, 6), left)].

% A short game, one decision after another. The history grows as the
% seats play, exactly as a client would build it.
test(short_game_sequence) :-
    % Seat 0 opens with the double six: ends are 6 and 6.
    P1 = [played(0, t(6, 6), left)],
    legal_moves(game(1, [t(6, 2), t(1, 1), t(6, 4)], P1), M1),
    M1 == [move(t(2, 6), left), move(t(4, 6), left)],

    % Seat 1 plays t(6,2) on the left: ends are 2 and 6.
    append(P1, [played(1, t(6, 2), left)], P2),
    legal_moves(game(2, [t(2, 5), t(0, 3), t(5, 6)], P2), M2),
    M2 == [move(t(2, 5), left), move(t(5, 6), right)],

    % Seat 2 plays t(5,6) on the right: ends are 2 and 5.
    append(P2, [played(2, t(5, 6), right)], P3),
    legal_moves(game(3, [t(0, 1), t(3, 4)], P3), M3),
    M3 == [pass],

    % Seat 3 passes. Seat 0 has doubles for both ends.
    append(P3, [passed(3)], P4),
    legal_moves(game(0, [t(5, 5), t(2, 2), t(0, 4)], P4), M4),
    M4 == [move(t(2, 2), left), move(t(5, 5), right)].

% Nothing in hand matches either end.
test(blocked_player_must_pass) :-
    Plays = [played(0, t(3, 5), left),
             played(1, t(5, 6), right)],   % ends: 3 and 6
    legal_moves(game(2, [t(0, 1), t(2, 4), t(5, 5)], Plays), M),
    M == [pass].

% A double fits the end it matches, and only that one.
test(doubles_on_each_end) :-
    legal_moves(game(0, [t(3, 3), t(5, 5), t(4, 4)],
                     [played(1, t(3, 5), left)]), M),
    M == [move(t(3, 3), left), move(t(5, 5), right)].

% Last tile of the hand.
test(last_tile_in_hand) :-
    legal_moves(game(0, [t(2, 2)],
                     [played(1, t(2, 5), left)]), M),
    M == [move(t(2, 2), left)].

% Same input, same output.
test(deterministic) :-
    Game = game(1, [t(5, 6), t(3, 4), t(3, 5)],
                [played(0, t(3, 5), left)]),
    legal_moves(Game, A),
    legal_moves(Game, B),
    A == B.

% The order of the tiles in the hand does not change the result.
test(hand_order_is_irrelevant) :-
    Plays = [played(1, t(3, 5), left)],
    legal_moves(game(0, [t(5, 6), t(3, 4), t(3, 5)], Plays), A),
    legal_moves(game(0, [t(3, 5), t(3, 4), t(5, 6)], Plays), B),
    A == B.

% Legality does not depend on the seat.
test(seat_is_irrelevant_for_legality) :-
    Plays = [played(1, t(3, 5), left)],
    Hand = [t(3, 4), t(5, 6), t(0, 0)],
    legal_moves(game(0, Hand, Plays), Expected),
    forall(between(1, 3, S),
           ( legal_moves(game(S, Hand, Plays), M),
             M == Expected )).

% Every offered move can really be applied to the board: the history
% with that move appended is still consistent.
test(every_move_can_be_applied) :-
    Plays = [played(1, t(3, 5), left)],
    legal_moves(game(0, [t(3, 4), t(5, 6), t(3, 5), t(0, 0)], Plays), Moves),
    Moves \== [pass],
    forall(member(move(Tile, Side), Moves),
           ( append(Plays, [played(0, Tile, Side)], New),
             engine_board:board_ends(New, _) )).

:- end_tests(integration).