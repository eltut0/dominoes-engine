:- module(engine, [
    legal_moves/2,   % +Game, -Moves
    choose_move/3    % +Game, +Options, -Move
]).

:- use_module(engine_rules, []).

/** <module> Public API of the domino engine (v1)

Stateless: every call receives the whole situation in a single term

    game(Seat, Hand, Plays)

  * Seat  : player number 0..3 (partners: 0-2 and 1-3).
  * Hand  : the player's CURRENT tiles (already without played ones),
            each one `t(A,B)`. The order of A and B is normalized
            internally to A =< B.
  * Plays : everything played so far, OLDEST FIRST, each one
            `played(Seat, Tile, Side)` (Side = left|right; the side of
            the first play is ignored) or `passed(Seat)`.

A move is `move(Tile, Side)` or `pass`.
The board is derived from Plays; it is never passed in.

v1 assumptions:
  * No opening rules: on an empty board every tile in Hand is legal.
  * Turn order is not checked: it is assumed to be Seat's turn.
  * Turns advance with increasing seat number, so the next player is
    (Seat+1) mod 4 and the partner is (Seat+2) mod 4.
  * Malformed input raises an exception (domain_error/type_error);
    it is a programming error, not a result.

Legality is defined in exactly one place (legal_moves/2). Humans and
bots both choose from its result, so no separate move validation exists.
The engine is fully deterministic: same Game and Options, same Move.
*/

%!  legal_moves(+Game, -Moves) is det.
%
%   Moves is the list of all legal moves for Seat.
%
%     * Sorted (standard order of terms) and free of duplicates.
%     * Equivalent moves are collapsed: if both board ends carry the
%       same value, a tile that fits is offered only as `left`.
%     * Never empty: when no tile fits, Moves is `[pass]`.
legal_moves(Game, Moves) :-
    engine_rules:legal_moves(Game, Moves).

%!  choose_move(+Game, +Options, -Move) is det.
%
%   Bot picks one move from legal_moves/2. It never produces a move
%   that is not in that list.
%
%   Options:
%     * strategy(Name) : the highest strategy the bot may use
%                        (default `first`). See below.
%
%   ## Strategies
%
%   There are five, ordered from simplest to most sophisticated:
%
%     | Level | Name      | What it prefers                          |
%     |-------|-----------|------------------------------------------|
%     | 1     | `first`   | The first move of legal_moves/2.         |
%     | 2     | `heavy`   | The tile with the most pips (A+B), to    |
%     |       |           | get rid of points early.                 |
%     | 3     | `double`  | Doubles, which get harder to place as    |
%     |       |           | the board closes.                        |
%     | 4     | `partner` | Moves that do NOT cover the end that the |
%     |       |           | partner exposed with their latest play   |
%     |       |           | (still open on the board), so the        |
%     |       |           | partner's plan is not destroyed.         |
%     | 5     | `block`   | Moves after which BOTH board ends show   |
%     |       |           | values the next player is known to lack  |
%     |       |           | (inferred from their earlier passes), so |
%     |       |           | they are forced to pass.                 |
%
%   Strategies 4 and 5 read the history in Plays (who played and
%   passed on what); they need no extra input.
%
%   ## Cascade
%
%   `strategy(Name)` does not select a single strategy; it selects the
%   TOP of a cascade that includes every strategy of lower level.
%   Starting from all legal moves, the bot runs the active strategies
%   from the highest level down to level 1:
%
%     1. A strategy looks at the remaining candidates. If at least one
%        fits its criterion, only those fits stay. If none fits (or the
%        criterion does not apply, e.g. no doubles in hand), it has no
%        opinion and keeps all candidates unchanged.
%     2. The next strategy down receives what is left and does the same.
%     3. Level 1 (`first`) always finishes the job: it takes the first
%        remaining candidate, so the result is always exactly one move.
%
%   So a complex strategy that finds nothing to do, or that leaves
%   several equally good options, hands the decision to the simpler
%   ones below it. Example with `strategy(block)`:
%
%       block   : can any move force the next player to pass?
%                 none        -> keep all moves
%       partner : which moves avoid covering the partner's end?
%                 several     -> keep those
%       double  : any doubles among them? no -> keep as is
%       heavy   : highest pip count among them -> keep those
%       first   : first of what remains
%
%   When Moves is `[pass]` the result is `pass` regardless of strategy.
%
%   ## Difficulty levels
%
%   Because every level includes all the lower ones, a client can
%   implement a difficulty system just by choosing how high the cascade
%   starts, for example:
%
%       easy   -> strategy(first)
%       medium -> strategy(double)
%       hard   -> strategy(partner)
%       expert -> strategy(block)
%
%   The engine has no notion of "difficulty"; the mapping lives in the
%   client. An unknown strategy name raises domain_error(strategy, Name).
choose_move(Game, Options, Move) :-
    engine_rules:choose_move(Game, Options, Move).