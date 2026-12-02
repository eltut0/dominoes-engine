:- module(engine_rules, [
    legal_moves/2,
    choose_move/3
]).

/** <module> Game rules and bot logic of the domino engine

Internal module: clients must use the `engine` module instead.
*/

%!  legal_moves(+Game, -Moves) is det.
%
%   Placeholder: always answers [pass]. Replaced step by step.
legal_moves(_Game, [pass]).

%!  choose_move(+Game, +Options, -Move) is det.
%
%   Placeholder: always passes. Implemented after legal_moves/2.
choose_move(_Game, _Options, pass).