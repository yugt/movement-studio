module PoseTest exposing (suite)

import Civil
import Expect
import Pose
import State exposing (Side(..))
import Test exposing (Test, describe, test)
import Watch.Cycloid as Cycloid


near : ( Float, Float, Float ) -> ( Float, Float, Float ) -> Expect.Expectation
near ( a, b, c ) ( x, y, z ) =
    Expect.all
        [ \_ -> x |> Expect.within (Expect.Absolute 1.0e-9) a
        , \_ -> y |> Expect.within (Expect.Absolute 1.0e-9) b
        , \_ -> z |> Expect.within (Expect.Absolute 1.0e-9) c
        ]
        ()


suite : Test
suite =
    describe "Poses, dates and phases"
        [ test "turn about a point, then move" <|
            \_ ->
                Pose.turn ( 1, 0 ) (pi / 2)
                    |> Pose.andThen (Pose.move 0 0 3)
                    |> (\p -> Pose.apply p ( 2, 0, 0 ))
                    |> near ( 1, 1, 3 )
        , test "turning the case over keeps 12 at the top and swaps left and right" <|
            \_ ->
                Pose.turnAbout ( 0, 0, 5.35 ) ( 0, 1, 0 ) pi
                    |> (\p -> Pose.apply p ( 3, 4, 10.7 ))
                    |> near ( -3, 4, 0 )
        , test "composition is the two motions in order" <|
            \_ ->
                let
                    a =
                        Pose.turnAbout ( 1, 2, 3 ) ( 1, 1, 0 ) 0.7

                    b =
                        Pose.turnAbout ( -2, 0, 1 ) ( 0, 1, 1 ) -1.9

                    point =
                        ( 0.3, -4, 2 )
                in
                near (Pose.apply b (Pose.apply a point)) (Pose.apply (Pose.andThen b a) point)
        , test "civil days round trip across leap years" <|
            \_ ->
                List.range -800 800
                    |> List.map ((*) 137)
                    |> List.filter (\n -> Civil.days (Civil.date n) /= n)
                    |> Expect.equal []
        , test "known dates" <|
            \_ ->
                Expect.equal
                    ( Civil.date 0, Civil.days (Civil.Date 2000 3 1), Civil.weekday (Civil.days (Civil.Date 2027 1 1)) )
                    ( Civil.Date 1970 1 1, 11017, 4 )
        , test "times parse, and nonsense does not" <|
            \_ ->
                List.map Civil.parse [ "1970-01-02T01:02:03", "1970-01-02", "2027-02-29", "2027-01-01T24:00", "soon" ]
                    |> Expect.equal [ Just 90123, Just 86400, Nothing, Nothing, Nothing ]
        , test "the case swings in real time whatever the watch's speed" <|
            \_ ->
                let
                    s =
                        State.initial 100

                    turned =
                        State.advance { real = 0.45, watch = 450 } { s | side = CalendarSide }
                in
                Expect.equal ( 550, 0.5 ) ( turned.seconds, turned.turn )
        , test "meshing phases put a space where the driver has a tooth" <|
            \_ ->
                let
                    phase =
                        Cycloid.meshPhase { line = 0, phase = 0, n = 40, m = 10 }

                    -- Seen from the driven wheel the driver is at angle pi; a
                    -- space lies half a pitch from a tooth.
                    teeth =
                        (pi - phase) / (2 * pi / 10)
                in
                teeth - toFloat (floor teeth) |> Expect.within (Expect.Absolute 1.0e-9) 0.5
        ]
