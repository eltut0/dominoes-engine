:- use_module('../engine').
:- use_module(library(plunit)).
:- use_module(library(lists)).
:- use_module(library(apply)).

:- begin_tests(bot).

% ---------------------------------------------------------------------
% Fixtures
% ---------------------------------------------------------------------

% Seat 1 passed twice (on ends 2-4 and 6-5), so it lacks 2, 4, 5 and 6.
% The partner of seat 0 (seat 2) last played t(2,6) and exposed the 6.
% Ends: 6 and 5. Seat 0 is about to play.
several_blockers_history([played(0, t(2, 4), left),
                          passed(1),
                          played(2, t(2, 6), left),
                          passed(3),
                          played(0, t(4, 5), right),
                          passed(1),
                          passed(2),
                          passed(3)]).

% Seat 1 opens t(3,5), seat 2 (partner of seat 0) plays t(5,6).
% Nobody has passed. Ends: 3 and 6.
no_passes_history([played(1, t(3, 5), left),
                   played(2, t(5, 6), right)]).

% ---------------------------------------------------------------------
% Difficulty levels (the mapping lives in the client; here it is just
% the same table the API documents)
%
%   easy -> first, medium -> double, hard -> partner, expert -> block
% ---------------------------------------------------------------------

test(easy_is_first) :-
    several_blockers_history(P),
    Game = game(0, [t(4, 6), t(2, 5), t(1, 5), t(0, 6), t(3, 5)], P),
    choose_move(Game, [strategy(first)], M),
    M == move(t(0, 6), left).
test(medium_is_double) :-
    several_blockers_history(P),
    Game = game(0, [t(4, 6), t(2, 5), t(1, 5), t(0, 6), t(3, 5)], P),
    choose_move(Game, [strategy(double)], M),
    M == move(t(4, 6), left).
test(hard_is_partner) :-
    several_blockers_history(P),
    Game = game(0, [t(4, 6), t(2, 5), t(1, 5), t(0, 6), t(3, 5)], P),
    choose_move(Game, [strategy(partner)], M),
    M == move(t(3, 5), right).
test(expert_is_block) :-
    several_blockers_history(P),
    Game = game(0, [t(4, 6), t(2, 5), t(1, 5), t(0, 6), t(3, 5)], P),
    choose_move(Game, [strategy(block)], M),
    M == move(t(2, 5), right).

test(expert_equals_hard_without_block_information) :-
    % Seat 1 (the next player) never passed: block has no opinion, so
    % it behaves exactly like partner.
    no_passes_history(P),
    Game = game(0, [t(6, 1), t(3, 4), t(0, 0)], P),
    choose_move(Game, [strategy(partner)], Hard),
    choose_move(Game, [strategy(block)], Expert),
    Hard == move(t(3, 4), left),
    Expert == Hard.

% ---------------------------------------------------------------------
% Full games: the bot plays the four seats from the opening to the end.
% The checks are about the engine, not about who wins:
%   * every chosen move is in legal_moves/2;
%   * `pass` is chosen exactly when [pass] is the only legal move;
%   * the history stays consistent (legal_moves/2 re-derives the board
%     at every turn and would raise otherwise);
%   * no tile is lost or created;
%   * the game ends with an empty hand or four passes in a row.
% ---------------------------------------------------------------------

test(every_strategy_plays_full_games) :-
    forall(( member(Deal, [normal, reversed, shuffled]),
             member(S, [first, heavy, double, partner, block]) ),
           ( deal_hands(Deal, Hands),
             simulate([S, S, S, S], Hands, Plays, Final),
             check_game(Plays, Final) )).

test(mixed_tables_play_full_games) :-
    % Teams with different levels: seats 0-2 against seats 1-3.
    forall(( member(Deal, [normal, reversed, shuffled]),
             member(Table, [[block, first, block, first],
                            [first, block, first, block],
                            [partner, double, heavy, block]]) ),
           ( deal_hands(Deal, Hands),
             simulate(Table, Hands, Plays, Final),
             check_game(Plays, Final) )).

test(full_game_is_deterministic) :-
    deal_hands(shuffled, Hands),
    Table = [block, first, partner, heavy],
    simulate(Table, Hands, Plays1, Final1),
    simulate(Table, Hands, Plays2, Final2),
    Plays1 == Plays2,
    Final1 == Final2.

% ---------------------------------------------------------------------
% Test helpers (they only live in this file)
% ---------------------------------------------------------------------

%   all_tiles(-Tiles): the 28 tiles of the double-six set, normalized.
all_tiles(Tiles) :-
    findall(t(A, B), ( between(0, 6, A), between(A, 6, B) ), Tiles).

%   deal_hands(+Name, -Hands): 4 hands of 7 tiles. Name picks one of
%   three fixed (deterministic) orders of the set before dealing.
deal_hands(Name, Hands) :-
    all_tiles(Tiles),
    order(Name, Tiles, Ordered),
    deal(Ordered, Hands).

order(normal, Tiles, Tiles).
order(reversed, Tiles, Reversed) :-
    reverse(Tiles, Reversed).
order(shuffled, Tiles, Shuffled) :-
    % 5 and 28 are coprime, so I*5 mod 28 visits every position once.
    findall(T, ( between(0, 27, I),
                 K is (I * 5) mod 28,
                 nth0(K, Tiles, T) ),
            Shuffled).

%   deal(+Tiles, -Hands): one tile to each seat in turn.
deal([], [[], [], [], []]).
deal([A, B, C, D|Rest], [[A|H0], [B|H1], [C|H2], [D|H3]]) :-
    deal(Rest, [H0, H1, H2, H3]).

%   simulate(+Strategies, +Hands, -Plays, -FinalHands)
%   Strategies has one strategy name per seat (0..3). Seat 0 opens.
simulate(Strategies, Hands, Plays, FinalHands) :-
    sim(0, Strategies, Hands, [], 0, Plays, FinalHands),
    !.

sim(Seat, Strategies, Hands, Plays, Passes, FinalPlays, FinalHands) :-
    (   memberchk([], Hands)          % someone went out
    ->  FinalPlays = Plays,
        FinalHands = Hands
    ;   Passes >= 4                   % four passes in a row: blocked
    ->  FinalPlays = Plays,
        FinalHands = Hands
    ;   nth0(Seat, Hands, Hand),
        nth0(Seat, Strategies, Strategy),
        Game = game(Seat, Hand, Plays),
        legal_moves(Game, Legal),
        choose_move(Game, [strategy(Strategy)], Move),
        must_hold(memberchk(Move, Legal), legal_move),
        (   Legal == [pass]
        ->  must_hold(Move == pass, pass_when_forced)
        ;   must_hold(Move \== pass, no_pass_when_a_move_exists)
        ),
        advance(Move, Seat, Hand, Hands, Plays, Passes,
                NewHands, NewPlays, NewPasses),
        Next is (Seat + 1) mod 4,
        sim(Next, Strategies, NewHands, NewPlays, NewPasses,
            FinalPlays, FinalHands)
    ).

%   advance(+Move, +Seat, +Hand, +Hands, +Plays, +Passes,
%           -NewHands, -NewPlays, -NewPasses)
advance(pass, Seat, _Hand, Hands, Plays, Passes,
        Hands, NewPlays, NewPasses) :-
    append(Plays, [passed(Seat)], NewPlays),
    NewPasses is Passes + 1.
advance(move(Tile, Side), Seat, Hand, Hands, Plays, _Passes,
        NewHands, NewPlays, 0) :-
    append(Plays, [played(Seat, Tile, Side)], NewPlays),
    selectchk(Tile, Hand, NewHand),
    nth0(Seat, Hands, _, Rest),
    nth0(Seat, NewHands, NewHand, Rest).

%   check_game(+Plays, +FinalHands)
check_game(Plays, Hands) :-
    include(is_played, Plays, Played),
    length(Played, PlayedCount),
    maplist(length, Hands, Lengths),
    sum_list(Lengths, InHand),
    Total is PlayedCount + InHand,
    must_hold(Total =:= 28, tiles_are_conserved),
    must_hold(game_is_over(Hands, Plays), game_ended_properly).

is_played(played(_, _, _)).

game_is_over(Hands, Plays) :-
    (   memberchk([], Hands)
    ->  true
    ;   last_four_are_passes(Plays)
    ).

last_four_are_passes(Plays) :-
    length(Last, 4),
    append(_, Last, Plays),
    !,
    forall(member(P, Last), P = passed(_)).

%   must_hold(+Goal, +Label): fail loudly, saying which check broke.
must_hold(Goal, Label) :-
    (   call(Goal)
    ->  true
    ;   throw(failed_check(Label))
    ).

:- end_tests(bot).