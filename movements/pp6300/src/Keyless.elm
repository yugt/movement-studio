module Keyless exposing (fits, parts, pose, seats, studies)

{-| Crown positions, winding of both barrel pairs and hand setting.
-}

import Cad.Solid exposing (Solid)
import Keyless.Dial as Dial
import Keyless.Stem as Stem
import Keyless.Turn as Turn
import Keyless.Winding as Winding
import Part exposing (Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (Corrector(..), Crown(..), State, StrikeKind(..))


parts : List Part
parts =
    Stem.parts ++ Winding.parts ++ Dial.parts


{-| What `Frame` cuts from the plate for this module.
-}
seats : List Solid
seats =
    Dial.seats


pose : State -> List ( String, Pose )
pose state =
    Stem.poses state ++ Winding.poses state ++ Dial.poses state


fits : List Fit
fits =
    []


{-| Every position of the crown, a tooth of each winding train in eight steps,
winding from empty to full, setting round half a day, the alarm round a day and
the repeater's push.
-}
studies : List Study
studies =
    let
        start =
            State.initial 36000

        positions =
            List.map (\c -> { start | crown = c }) [ Winding, AlarmSetting, HandSetting ]

        steps n turns position =
            List.map (\i -> Turn.crown (turns * toFloat i / toFloat n) { start | crown = position }) (List.range 1 n)

        -- A face tooth passes in a tenth of a crown turn.
        meshes =
            steps 8 0.1 Winding
                ++ steps 8 -0.1 Winding
                ++ steps 8 0.1 AlarmSetting
                ++ steps 8 0.1 HandSetting

        reserves =
            List.map
                (\i ->
                    let
                        k =
                            toFloat i / 12
                    in
                    { start | reserve = { going = k, strike = k }, winding = { way = 1, strike = k * 11 } }
                )
                (List.range 0 12)

        -- Every corrector and both second-zone pushers, through a press.
        correctors =
            List.concatMap
                (\which ->
                    List.map
                        (\i ->
                            let
                                s =
                                    Turn.correct which start
                            in
                            { s | press = Maybe.map (\p -> { p | elapsed = 0.8 * toFloat i / 10 }) s.press }
                        )
                        (List.range 1 10)
                )
                [ DayCorrector, DateCorrector, MonthCorrector, MoonCorrector, YearForward, YearBack ]

        zones =
            List.concatMap
                (\( ahead, hours ) ->
                    List.map
                        (\i -> { start | zoneHours = hours, push = Just { ahead = ahead, elapsed = State.pushSeconds * toFloat i / 24 } })
                        (List.range 0 23)
                )
                [ ( True, 1 ), ( False, 23 ) ]

        pushed =
            List.map (\i -> { start | striking = Just { kind = Repeater, elapsed = 0.45 * toFloat i / 8 } }) (List.range 1 8)
    in
    [ { name = "keyless positions", states = positions ++ pushed }
    , { name = "keyless meshes", states = meshes }
    , { name = "keyless controls", states = correctors ++ zones }
    , { name = "keyless travel", states = reserves ++ steps 16 6 HandSetting ++ steps 12 8 AlarmSetting }
    ]
