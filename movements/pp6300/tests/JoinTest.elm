module JoinTest exposing (suite)

{-| Parts of different modules that are fixed to each other turn together.
-}

import Dict
import Expect
import Modules
import Pose
import State exposing (State)
import Test exposing (Test, describe, test)


states : List ( String, State )
states =
    let
        s =
            State.initial 36000
    in
    [ ( "running", s ), ( "between beats", { s | seconds = 40123.77 } ), ( "set by hand", { s | setting = 4500 } ) ]


{-| How far a point of the first part strays from the second.
-}
strays : String -> String -> State -> Maybe Float
strays a b state =
    let
        poses =
            Dict.fromList (Modules.pose state)

        seen id =
            Dict.get id poses |> Maybe.map (\p -> Pose.apply p ( 1, 0, 0 ))
    in
    Maybe.map2 (\( x, y, _ ) ( u, v, _ ) -> sqrt ((x - u) ^ 2 + (y - v) ^ 2)) (seen a) (seen b)


suite : Test
suite =
    describe "joined modules"
        [ test "the calendar's driving wheels turn with the centre arbor" <|
            \_ ->
                states
                    |> List.filter (\( _, s ) -> strays "calendar-centre-drive" "centre-arbor" s |> Maybe.map (\d -> d > 1.0e-6) |> Maybe.withDefault True)
                    |> List.map Tuple.first
                    |> Expect.equal []
        , test "a wheel that turns otherwise is noticed" <|
            \_ ->
                strays "calendar-idler-1" "centre-arbor" (State.initial 40123)
                    |> Maybe.withDefault 0
                    |> Expect.greaterThan 0.01
        ]
