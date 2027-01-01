module AssemblyMotionTest exposing (suite)

import Assembly
import Dict exposing (Dict)
import Drive
import Expect
import Model exposing (Pose, State)
import Test exposing (Test, describe, test)


poses : State -> Dict String Pose
poses =
    Assembly.posesByModule >> Dict.fromList


close : Float -> Float -> Bool
close a b =
    abs (a - b) < 1.0e-8


atAngle : Dict String Pose -> Float -> String -> Bool
atAngle parts expected id =
    case Dict.get id parts of
        Just p ->
            -- A star can wrap back to zero at midnight.
            close 0 (atan2 (sin (p.angle - expected)) (cos (p.angle - expected)))

        Nothing ->
            False


midnight : String -> Float -> Float -> Test
midnight date days weeks =
    test ("the hands ride their arbors through midnight on " ++ date) <|
        \_ ->
            let
                rest =
                    Model.rest

                start =
                    { rest | civil = Drive.parseDate (date ++ "T23:59") |> Maybe.withDefault 0 }

                before =
                    poses start

                tracks seconds =
                    let
                        now =
                            poses (Drive.advance seconds 1 start)

                        turn steps count arbor hands =
                            case Dict.get arbor before of
                                Just p ->
                                    List.all (atAngle now (p.angle - 2 * pi * steps / count * clamp 0 1 (seconds / 60))) (arbor :: hands)

                                Nothing ->
                                    False
                    in
                    turn days 31 "astro.cal-date-arbor" [ "date-hand", "date-ring" ]
                        && turn weeks 52 "astro.cal-week-pipe" [ "week-hand", "week-hand-tip" ]
            in
            List.filter (not << tracks) [ 0, 1, 15, 30, 45, 59, 60, 61 ] |> Expect.equal []


inPhase : Dict String Pose -> Bool
inPhase parts =
    case Dict.get "tourbillon-cage-pinion" parts of
        Just cage ->
            let
                follows id teeth driver =
                    Dict.get id parts
                        |> Maybe.map (\p -> close 0 (teeth * p.angle + driver * cage.angle))
                        |> Maybe.withDefault False
            in
            follows "third" 96 12
                && follows "tourbillon-drive-wheel" 1 -1
                && follows "chrono-coupling-1" 38 100
                && follows "chrono-wheel" 1 1

        Nothing ->
            False


suite : Test
suite =
    describe "Motion across modules"
        [ midnight "2025-08-29" 1 0
        , midnight "2027-02-28" 4 1
        , midnight "2024-02-29" 3 0
        , midnight "2023-12-31" 1 1
        , test "both cage meshes stay in phase across two beats, with no winding creep" <|
            \_ ->
                let
                    coupled =
                        Drive.chronoPush Model.rest |> Drive.advance 0.4 0

                    ok i =
                        let
                            s =
                                Drive.advance (toFloat i / 600) 1 coupled
                        in
                        inPhase (poses s) && List.all (close 0) (Assembly.rolls s)
                in
                Expect.all
                    [ \_ -> Expect.equal True (List.member ( "third_teeth", "tourbillon-cage-pinion" ) Assembly.meshes)
                    , \_ -> List.filter (not << ok) (List.range 0 200) |> Expect.equal []
                    ]
                    ()
        , test "the locked cage holds both neighbours still and completes a turn per minute" <|
            \_ ->
                let
                    running t =
                        poses (Drive.advance t 1 Model.rest)

                    locked t =
                        let
                            p =
                                running t
                        in
                        atAngle p (degrees -1) "tourbillon-cage-pinion"
                            && atAngle p (degrees 0.125) "third"
                            && atAngle p (degrees (100 / 38)) "chrono-coupling-1"
                in
                Expect.all
                    [ \_ -> List.all locked [ 1 / 6 - 0.01, 1 / 6 ] |> Expect.equal True
                    , \_ -> Dict.get "tourbillon-drive-wheel" (running 60) |> Maybe.map (.angle >> close (-2 * pi)) |> Expect.equal (Just True)
                    ]
                    ()
        , test "a dephased third wheel or coupling is detected" <|
            \_ ->
                let
                    shifted id =
                        poses Model.rest |> Dict.update id (Maybe.map (\p -> { p | angle = p.angle + degrees 0.001 }))
                in
                List.map (shifted >> inPhase) [ "third", "chrono-coupling-1" ] |> Expect.equal [ False, False ]
        ]
