module Keyless.Plan exposing (..)

{-| The places, tooth counts and ratios of the keyless work, and how far each
arbor stands turned. All of it is our design: no source shows this work.
-}

import Going.Escapement as Escapement
import Kit exposing (Point, polar)
import Layout
import State exposing (Crown(..), State)
import Watch.Cycloid as Cycloid



-- Stem


stemY : Float
stemY =
    -0.3


stemZ : Float
stemZ =
    4.9


{-| How far out the stem stands.
-}
pull : Crown -> Float
pull crown =
    case crown of
        Winding ->
            0

        AlarmSetting ->
            0.7

        HandSetting ->
            1.4


{-| The sliding pinion's teeth along the stem.
-}
slideX : Crown -> Float
slideX crown =
    12.4 - pull crown * 0.8 / 0.7


pinionTeeth : Int
pinionTeeth =
    10


faceTeeth : Int
faceTeeth =
    22


pinionPitch : Float
pinionPitch =
    0.85


facePitch : Float
facePitch =
    pinionPitch * toFloat faceTeeth / toFloat pinionTeeth


windingPinionX : Float
windingPinionX =
    13.15



-- Wheel arbors


crownAxis : Point
crownAxis =
    ( windingPinionX + facePitch, stemY )


handAxis : Point
handAxis =
    ( slideX HandSetting - facePitch, stemY )


alarmAxis : Point
alarmAxis =
    ( slideX AlarmSetting + facePitch, stemY )


spurModule : Float
spurModule =
    0.16


crownTeeth : Int
crownTeeth =
    28


idlerTeeth : Int
idlerTeeth =
    14


goingIdlerTeeth : Int
goingIdlerTeeth =
    32


strikeIdlerTeeth : Int
strikeIdlerTeeth =
    28


ratchetTeeth : Int
ratchetTeeth =
    36


strikeRatchetTeeth : Int
strikeRatchetTeeth =
    28


handTeeth : Int
handTeeth =
    28


risingTeeth : Int
risingTeeth =
    10


{-| The wheel on the rising arbor that hand setting turns, on the time face.
-}
risingAxis : Point
risingAxis =
    ( Tuple.first handAxis - apart handTeeth risingTeeth, stemY )


apart : Int -> Int -> Float
apart a b =
    spurModule * toFloat (a + b) / 2


goingRatchet : Point
goingRatchet =
    ( Layout.goingBarrel.x, Layout.goingBarrel.y )


strikeRatchet : Point
strikeRatchet =
    ( Layout.strikeBarrel.x, Layout.strikeBarrel.y )


angleTo : Point -> Point -> Float
angleTo ( ax, ay ) ( bx, by ) =
    atan2 (by - ay) (bx - ax)


distance : Point -> Point -> Float
distance ( ax, ay ) ( bx, by ) =
    sqrt ((bx - ax) ^ 2 + (by - ay) ^ 2)


{-| A point at distance `ra` from `a` and `rb` from `b`, to one side of the line.
-}
between : Float -> Point -> Float -> Point -> Float -> Point
between side a ra b rb =
    let
        d =
            distance a b

        along =
            (ra ^ 2 - rb ^ 2 + d ^ 2) / (2 * d)

        aside =
            sqrt (max 0 (ra ^ 2 - along ^ 2))
    in
    polar a ra (angleTo a b + side * atan2 aside along)



-- The rocking bar


{-| How far the bar swings either way from the middle.
-}
rock : Float
rock =
    degrees 7


{-| Where the two idlers stand when in mesh.
-}
goingEngaged : Point
goingEngaged =
    polar crownAxis (apart crownTeeth idlerTeeth) (degrees -94)


strikeEngaged : Point
strikeEngaged =
    polar crownAxis (apart crownTeeth idlerTeeth) (degrees 121)


goingIdler : Point
goingIdler =
    between 1 goingEngaged (apart idlerTeeth goingIdlerTeeth) goingRatchet (apart goingIdlerTeeth ratchetTeeth)


strikeIdler : Point
strikeIdler =
    between -1 strikeEngaged (apart idlerTeeth strikeIdlerTeeth) strikeRatchet (apart strikeIdlerTeeth strikeRatchetTeeth)



-- Rest phases along the two winding trains


meshed : Point -> Float -> Int -> Point -> Int -> Float
meshed driver phase n driven m =
    Cycloid.meshPhase { line = angleTo driver driven, phase = phase, n = n, m = m }


goingIdlerPhase : Float
goingIdlerPhase =
    meshed goingRatchet 0 ratchetTeeth goingIdler goingIdlerTeeth


goingRockerPhase : Float
goingRockerPhase =
    meshed goingIdler goingIdlerPhase goingIdlerTeeth goingEngaged idlerTeeth


crownPhase : Float
crownPhase =
    meshed goingEngaged goingRockerPhase idlerTeeth crownAxis crownTeeth


strikeRockerPhase : Float
strikeRockerPhase =
    meshed crownAxis crownPhase crownTeeth strikeEngaged idlerTeeth


strikeIdlerPhase : Float
strikeIdlerPhase =
    meshed strikeEngaged strikeRockerPhase idlerTeeth strikeIdler strikeIdlerTeeth


strikeRatchetPhase : Float
strikeRatchetPhase =
    meshed strikeIdler strikeIdlerPhase strikeIdlerTeeth strikeRatchet strikeRatchetTeeth



-- Turns


{-| Turns of a ratchet from empty to full, as the barrels'.
-}
goingTurns : Float
goingTurns =
    toFloat Layout.going.barrelTurnsUsed


strikeTurns : Float
strikeTurns =
    toFloat Layout.strike.barrelTurnsUsed


{-| Ratchet turns for one turn of the crown.
-}
windingRatio : Float
windingRatio =
    toFloat (pinionTeeth * crownTeeth) / toFloat (faceTeeth * ratchetTeeth)


strikeWindingRatio : Float
strikeWindingRatio =
    toFloat (pinionTeeth * crownTeeth) / toFloat (faceTeeth * strikeRatchetTeeth)


minutesPerCrownTurn : Float
minutesPerCrownTurn =
    180


{-| The setting wheel turns 0.7 times an hour, clockwise.
-}
settingTurnsPerHour : Float
settingTurnsPerHour =
    -- The cannon pinion turns once an hour; through the minute wheel the setting
    -- wheel passes as many teeth. The idlers hand those to the 13-leaf pinion.
    toFloat Layout.cannonPinion.teeth / 13


{-| Hours the hands gain for one clockwise turn of the crown.
-}
hoursPerCrownTurn : Float
hoursPerCrownTurn =
    toFloat (pinionTeeth * handTeeth) / toFloat (faceTeeth * risingTeeth) / settingTurnsPerHour


{-| The going ratchet's angle, as `Going` turns it.
-}
goingRatchetAngle : State -> Float
goingRatchetAngle state =
    -2 * pi * goingTurns * clamp 0 1 state.reserve.going


strikeRatchetAngle : State -> Float
strikeRatchetAngle state =
    2 * pi * state.winding.strike


{-| Which way the crown last wound: 1 the going barrels, -1 the strike's.
-}
way : State -> Int
way state =
    state.winding.way


barAngle : State -> Float
barAngle state =
    -(toFloat (way state)) * rock


{-| The crown wheel's turn, from whichever ratchet it drove last.
-}
crownWheelAngle : State -> Float
crownWheelAngle state =
    let
        ( ratchet, teeth ) =
            if state.winding.way < 0 then
                ( strikeRatchetAngle state, strikeRatchetTeeth )

            else
                ( goingRatchetAngle state, ratchetTeeth )
    in
    -ratchet * toFloat teeth / toFloat crownTeeth


risingAngle : State -> Float
risingAngle state =
    let
        -- the seconds the centre arbor stands at
        seconds =
            Escapement.released state * 3600 / toFloat Layout.going.vibrationsPerHour + state.setting
    in
    2 * pi * settingTurnsPerHour * seconds / 3600


handWheelAngle : State -> Float
handWheelAngle state =
    -(risingAngle state) * toFloat risingTeeth / toFloat handTeeth


{-| Clockwise as the alarm time grows.
-}
alarmWheelAngle : State -> Float
alarmWheelAngle state =
    -2 * pi * toFloat state.alarm.minutes / minutesPerCrownTurn * toFloat pinionTeeth / toFloat faceTeeth


{-| The stem's turn about +x, from the wheel the sliding pinion is in.
-}
stemAngle : State -> Float
stemAngle state =
    let
        ratio =
            toFloat faceTeeth / toFloat pinionTeeth
    in
    case state.crown of
        Winding ->
            -(crownWheelAngle state) * ratio

        AlarmSetting ->
            alarmWheelAngle state * ratio

        HandSetting ->
            handWheelAngle state * ratio
