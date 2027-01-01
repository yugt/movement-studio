module Going exposing (fits, hands, hidden, parts, pose, seats, studies)

{-| Going barrels, train, escapement, balance, motion work, second zone and
day/night, with the bridges that carry them. The moon is `Calendar`'s.
-}

import Cad.Solid exposing (Solid)
import Going.Balance as Balance
import Going.Barrels as Barrels
import Going.Bridges as Bridges
import Going.Escapement as Escapement
import Going.Gear as Gear
import Going.Motion as Motion
import Going.Train as Train
import Layout exposing (Rate, Wheel)
import Part exposing (Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State)


parts : List Part
parts =
    Motion.parts
        ++ Balance.parts
        ++ Train.parts
        ++ Barrels.parts
        ++ Bridges.parts


seats : List Solid
seats =
    Bridges.seats


{-| The parts that this state does not show: the other states of the springs.
-}
hidden : State -> List String
hidden =
    Barrels.hidden


{-| What the hands on the centre arbor and the second zone's tube show: the
seconds of the day that the hour and minute hands stand at, and the second
zone's bearing in degrees clockwise from twelve.
-}
hands : State -> { seconds : Float, zone : Float }
hands state =
    let
        seconds =
            Escapement.released state * 3600 / toFloat Layout.going.vibrationsPerHour + state.setting

        hour =
            Gear.turn Layout.rate.hour (seconds * toFloat Layout.going.vibrationsPerHour / 3600)
    in
    -- The tube's lead over the hour wheel, added to the hour hand's bearing.
    { seconds = seconds
    , zone = seconds / 120 + (hour - Motion.zoneTurn state hour) * 180 / pi
    }


pose : State -> List ( String, Pose )
pose state =
    let
        passed =
            Escapement.released state

        shown =
            passed + state.setting * toFloat Layout.going.vibrationsPerHour / 3600

        drum =
            Gear.turn Layout.rate.barrel passed
    in
    Train.poses passed state
        ++ Balance.poses state
        ++ Barrels.poses drum state
        ++ Motion.poses shown state


{-| Springs in alternative states share room, but only one is ever shown.
-}
fits : List Fit
fits =
    let
        states level =
            List.filter (String.contains level) Barrels.springIds

        pairs list =
            case list of
                first :: rest ->
                    List.map (Tuple.pair first) rest ++ pairs rest

                [] ->
                    []

        strip ( a, b ) =
            Part.fit a b 12 "states of one mainspring; only one is shown"

        joint i =
            Part.fit (coil i) (coil (i + 1)) 0.004 "one spring in rigid pieces: neighbours slide by their share of the swing"

        coil i =
            "hairspring-" ++ String.padLeft 2 '0' (String.fromInt i)
    in
    Train.fits
        ++ List.map strip (pairs (states "upper") ++ pairs (states "lower"))
        ++ List.map joint (List.range 1 (List.length Balance.coils - 1))


{-| Eight moments across one tooth of every mesh, a full oscillation of the
balance in fine steps, every reserve, and the pushers at several hours.
-}
studies : List Study
studies =
    let
        pitch ( driver, r ) =
            3600 * toFloat r.hours / toFloat (abs r.turns * driver.teeth)

        across seconds =
            List.map (\i -> State.initial (seconds * toFloat i / 8)) (List.range 1 8)

        -- Two beats are 2/7 s.
        oscillation =
            List.map (\i -> State.initial (3600 + toFloat i / 48 * 2 / 7)) (List.range 0 47)

        -- A balance weight passes every part under the rim in a quarter turn.
        reserves =
            List.map
                (\i ->
                    let
                        s =
                            State.initial (toFloat i * 131.3)
                    in
                    { s | reserve = { going = toFloat i / 12, strike = 0.5 } }
                )
                (List.range 0 12)

        pushes =
            List.concatMap
                (\( ahead, seconds ) ->
                    List.map
                        (\i ->
                            let
                                s =
                                    State.initial seconds
                            in
                            { s
                                | zoneHours =
                                    if ahead then
                                        1

                                    else
                                        23
                                , push = Just { ahead = ahead, elapsed = State.pushSeconds * toFloat i / 24 }
                            }
                        )
                        (List.range 0 23)
                )
                (List.concatMap (\h -> [ ( True, h ), ( False, h ) ]) [ 0, 1200, 2400, 5000 ])

        -- Through twelve hours, so that hands, jumper and disc come all round.
        day =
            List.map (\i -> State.initial (toFloat i * 3599.3)) (List.range 1 24)
    in
    [ { name = "train"
      , states =
            List.concatMap (pitch >> across)
                [ ( Layout.goingDrum, Layout.rate.barrel )
                , ( Layout.intermediateWheel, Layout.rate.intermediate )
                , ( Gear.centreWheel, Layout.rate.centre )
                , ( Gear.thirdWheel, Layout.rate.third )
                , ( Layout.fourthWheel, Layout.rate.fourth )
                ]
      }
    , { name = "motion work"
      , states =
            List.concatMap (pitch >> across)
                [ ( Layout.cannonPinion, Layout.rate.centre ), ( Layout.minutePinion, Layout.rate.minute ) ]
                ++ day
      }
    , { name = "balance", states = oscillation }
    , { name = "reserve", states = reserves }
    , { name = "second zone", states = pushes }
    ]
