:- module(engine_tile, [
    normalize_tile/2,   % +Tile, -Normalized
    valid_tile/1,       % +Tile
    other_end/3         % +Tile, +Value, -Other
]).

:- use_module(library(error)).

/** <module> Tile helpers of the domino engine

A tile is `t(A,B)` with A and B integers in 0..6 (double-six set).
Internal module: clients must use the `engine` module instead.
*/

%!  valid_tile(+Tile) is det.
%
%   True if Tile is `t(A,B)` with A and B in 0..6. Otherwise raises:
%
%     * instantiation_error if Tile (or a pip) is unbound.
%     * type_error(tile, Tile) if Tile is not `t(_,_)`.
%     * type_error(integer, Pip) if a pip is not an integer.
%     * domain_error(pip, Pip) if a pip is outside 0..6.
valid_tile(Tile) :-
    must_be(nonvar, Tile),
    (   Tile = t(A, B)
    ->  true
    ;   type_error(tile, Tile)
    ),
    valid_pip(A),
    valid_pip(B).

valid_pip(Pip) :-
    must_be(integer, Pip),
    (   between(0, 6, Pip)
    ->  true
    ;   domain_error(pip, Pip)
    ).

%!  normalize_tile(+Tile, -Normalized) is det.
%
%   Normalized has its pips ordered so that A =< B.
%   Example: t(5,2) becomes t(2,5).
normalize_tile(Tile, t(Low, High)) :-
    valid_tile(Tile),
    Tile = t(A, B),
    Low is min(A, B),
    High is max(A, B).

%!  other_end(+Tile, +Value, -Other) is semidet.
%
%   Other is the pip on the opposite side of Tile from Value.
%   Fails if Value is not a pip of Tile. For a double, Other is Value.
%
%   Example: other_end(t(2,5), 5, X) gives X = 2.
other_end(Tile, Value, Other) :-
    valid_tile(Tile),
    Tile = t(A, B),
    (   Value =:= A
    ->  Other = B
    ;   Value =:= B
    ->  Other = A
    ).