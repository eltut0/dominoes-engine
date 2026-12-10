:- use_module('../engine_history').
:- use_module('../engine_board').
:- use_module(library(plunit)).
:- use_module(library(lists)).

:- begin_tests(timeline).

test(empty_history) :-
    timeline([], T),
    T == [].
test(opening_play_is_normalized) :-
    timeline([played(0, t(5, 3), right)], T),
    T == [turn(0, played(t(3, 5), right), empty, ends(3, 5))].
test(plays_and_passes_in_order) :-
    timeline([played(0, t(3, 5), left),
              passed(1),
              played(2, t(5, 6), right),
              played(3, t(1, 3), left)], T),
    T == [turn(0, played(t(3, 5), left), empty, ends(3, 5)),
          turn(1, passed, ends(3, 5), ends(3, 5)),
          turn(2, played(t(5, 6), right), ends(3, 5), ends(3, 6)),
          turn(3, played(t(1, 3), left), ends(3, 6), ends(1, 6))].
test(last_ends_match_board_ends) :-
    Plays = [played(0, t(3, 5), left),
             passed(1),
             played(2, t(5, 6), right),
             played(3, t(1, 3), left)],
    timeline(Plays, T),
    last(T, turn(_, _, _, Ends)),
    board_ends(Plays, Expected),
    Ends == Expected.
test(inconsistent_history_is_reported,
     throws(error(domain_error(fitting_tile, t(2, 4)-3), _))) :-
    timeline([played(0, t(3, 5), left),
              played(1, t(2, 4), left)], _).
test(unknown_play, throws(error(domain_error(play, jump(1)), _))) :-
    timeline([jump(1)], _).
test(plays_not_a_list, throws(error(type_error(list, foo), _))) :-
    timeline(foo, _).

:- end_tests(timeline).

:- begin_tests(seats).

test(partners_are_two_seats_apart) :-
    partner_seat(0, A),
    partner_seat(1, B),
    partner_seat(2, C),
    partner_seat(3, D),
    [A, B, C, D] == [2, 3, 0, 1].
test(next_seat_wraps_around) :-
    next_seat(0, A),
    next_seat(1, B),
    next_seat(2, C),
    next_seat(3, D),
    [A, B, C, D] == [1, 2, 3, 0].

:- end_tests(seats).

:- begin_tests(partner_open_ends).

% Helper: build the timeline and ask the question.
open_ends(Seat, Plays, Open) :-
    timeline(Plays, Timeline),
    partner_open_ends(Seat, Timeline, Open).

test(no_plays_at_all) :-
    open_ends(0, [], O),
    O == [].
test(partner_has_not_played) :-
    open_ends(0, [played(1, t(3, 5), left)], O),
    O == [].
test(partner_opened_both_ends_exposed) :-
    open_ends(0, [played(2, t(3, 5), left)], O),
    O == [left-3, right-5].
test(opening_side_is_ignored) :-
    open_ends(0, [played(2, t(3, 5), right)], O),
    O == [left-3, right-5].
test(partner_played_right_still_open) :-
    open_ends(0, [played(1, t(3, 5), left),
                  played(2, t(5, 6), right)], O),
    O == [right-6].
test(partner_played_left_still_open) :-
    open_ends(0, [played(1, t(3, 5), left),
                  played(2, t(1, 3), left)], O),
    O == [left-1].
test(end_covered_afterwards) :-
    % seat 3 plays t(6,2) on the right: the right end shows 2 now.
    open_ends(0, [played(1, t(3, 5), left),
                  played(2, t(5, 6), right),
                  played(3, t(6, 2), right)], O),
    O == [].
test(covered_by_a_double_stays_open) :-
    % t(6,6) on top keeps the value 6 showing.
    open_ends(0, [played(1, t(3, 5), left),
                  played(2, t(5, 6), right),
                  played(3, t(6, 6), right)], O),
    O == [right-6].
test(only_the_covered_end_is_dropped) :-
    % partner opened (3,5); seat 3 covers the right end with t(5,6).
    open_ends(0, [played(2, t(3, 5), left),
                  played(3, t(5, 6), right)], O),
    O == [left-3].
test(uses_last_partner_play) :-
    % seat 1, partner is seat 3. Seat 3 played twice: only the last
    % one counts (it exposed a 4 on the right).
    open_ends(1, [played(0, t(3, 5), left),
                  played(3, t(5, 6), right),
                  played(0, t(1, 3), left),
                  played(3, t(6, 4), right)], O),
    O == [right-4].
test(partner_passes_are_ignored) :-
    open_ends(0, [played(1, t(3, 5), left),
                  played(2, t(5, 6), right),
                  passed(3), passed(0), passed(1), passed(2)], O),
    O == [right-6].
test(wraps_around_for_seat_3) :-
    % seat 3 has seat 1 as partner.
    open_ends(3, [played(1, t(3, 5), left)], O),
    O == [left-3, right-5].

:- end_tests(partner_open_ends).

:- begin_tests(missing_values).

% Helper: build the timeline and ask the question.
missing(Seat, Plays, Values) :-
    timeline(Plays, Timeline),
    missing_values(Seat, Timeline, Values).

test(empty_timeline) :-
    missing(1, [], V),
    V == [].
test(never_passed) :-
    missing(1, [played(0, t(3, 5), left),
                played(1, t(5, 6), right)], V),
    V == [].
test(one_pass_reveals_both_ends) :-
    missing(1, [played(0, t(3, 5), left),
                passed(1)], V),
    V == [3, 5].
test(passes_accumulate_over_time) :-
    % first pass on ends 3 and 5, second pass on ends 3 and 6.
    missing(1, [played(0, t(3, 5), left),
                passed(1),
                played(2, t(5, 6), right),
                passed(1)], V),
    V == [3, 5, 6].
test(equal_ends_give_one_value) :-
    missing(1, [played(0, t(4, 4), left),
                passed(1)], V),
    V == [4].
test(sorted_and_without_duplicates) :-
    % passes on ends 6-5 and on ends 1-5: the 5 repeats.
    missing(2, [played(0, t(3, 5), left),
                played(1, t(3, 6), left),
                passed(2),
                played(3, t(6, 1), left),
                passed(2)], V),
    V == [1, 5, 6].
test(only_the_passes_of_that_seat_count) :-
    Plays = [played(0, t(3, 5), left),
             passed(1),
             played(2, t(5, 6), right),
             passed(3)],
    missing(1, Plays, V1),
    missing(3, Plays, V3),
    missing(0, Plays, V0),
    [V1, V3, V0] == [[3, 5], [3, 6], []].
test(pass_on_empty_board_reveals_nothing) :-
    missing(0, [passed(0)], V),
    V == [].
test(playing_later_does_not_erase_knowledge) :-
    % seat 1 passed on 3-5 and later played t(3,2): still no 3 or 5
    % is assumed to have been in their hand at the time of the pass.
    missing(1, [played(0, t(3, 5), left),
                passed(1),
                played(1, t(3, 2), left)], V),
    V == [3, 5].

:- end_tests(missing_values).