module Alarm.Release exposing (leverTurn, minuteStarTurn, parts, pose)

{-| The trigger: a cam on the 24-hour wheel opens for a few minutes about the
set time, and a star of twelve on the minute wheel drops once a quarter, two
minutes before it. The release lever falls only when both let it. And the flag
under the bell window with the slide from the pusher at 2 o'clock.
-}

import Alarm.Plan as Plan
import Alarm.Train as Train
import Cad.Solid exposing (Solid(..))
import Going
import Going.Gear as Gear
import Kit exposing (Point, polar)
import Kit.Lever
import Kit.Print exposing (Face(..), Mark(..))
import Layout
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State exposing (State)
import Strike.Follow as Follow


ours : String -> Part.Evidence
ours =
    Part.inferred


patent : String -> Part.Evidence
patent =
    Part.evidence Part.Patent "CH703635"


z : Float -> Float -> Layout.Span
z =
    Kit.span


prism : Layout.Span -> List Point -> List ( Point, Float ) -> Solid
prism level outline holes =
    Kit.prism level { outline = outline, windows = [], holes = holes }


strip : Layout.Span -> List ( Point, Float ) -> Solid
strip level path =
    Kit.Lever.lever level { path = path, bosses = [], holes = [] }


camAxis : Point
camAxis =
    ( Layout.alarmSetting.x, Layout.alarmSetting.y )


starAxis : Point
starAxis =
    ( Layout.minute.x, Layout.minute.y )


noseRadius : Float
noseRadius =
    0.09


cam : { outer : Float, floor : Float, bearing : Float }
cam =
    { outer = 2.9, floor = 2.65, bearing = degrees -100 }


star : { low : Float, high : Float, bearing : Float }
star =
    { low = 0.95, high = 1.18, bearing = degrees 220 }


noseA : Point
noseA =
    polar camAxis (cam.floor + noseRadius) cam.bearing


noseB : Point
noseB =
    polar starAxis (star.low + noseRadius) star.bearing


{-| The lever's pivot, where the tangents at the two noses meet, so that each
nose moves straight out of its cam.
-}
pivot : Point
pivot =
    let
        ( ax, ay ) =
            noseA

        ( bx, by ) =
            noseB

        ( ux, uy ) =
            ( cos (cam.bearing + pi / 2), sin (cam.bearing + pi / 2) )

        ( vx, vy ) =
            ( cos (star.bearing + pi / 2), sin (star.bearing + pi / 2) )

        s =
            ((bx - ax) * vy - (by - ay) * vx) / (ux * vy - uy * vx)
    in
    ( ax + s * ux, ay + s * uy )


{-| The notch, in minutes of the 24-hour wheel about the release.
-}
notch : { before : Float, after : Float }
notch =
    { before = 9, after = 14 }


minutesOfDay : Float -> Float
minutesOfDay m =
    2 * pi * m / 1440


{-| The cam at the wheel's zero. The wheel stands at minus the two minutes of
the release when the alarm lets go.
-}
camOutline : List Point
camOutline =
    let
        at =
            cam.bearing + minutesOfDay (Plan.early / 60)

        -- The wheel turns counter-clockwise, so what passes the nose later
        -- lies clockwise on the cam.
        from =
            at - minutesOfDay notch.after

        to =
            at + minutesOfDay notch.before

        arc r a b n =
            List.map (\i -> polar camAxis r (a + (b - a) * toFloat i / toFloat n)) (List.range 0 n)
    in
    arc cam.floor from to 4 ++ arc cam.outer to (from + 2 * pi) 96


{-| Twelve ratchet teeth. Each rises through a quarter hour of the minute wheel
to a radial drop that passes the nose at minutes 13, 28, 43 and 58, and then
dwells low for the pin to lie in.
-}
starOutline : List Point
starOutline =
    let
        -- The minute wheel turns once in three hours.
        turnAt minutes =
            2 * pi * minutes / 180

        lead =
            asin (noseRadius / (star.low + noseRadius))

        drop =
            star.bearing - turnAt (15 - Plan.early / 60) + lead

        step =
            pi / 6
    in
    List.range 0 11
        |> List.concatMap
            (\k ->
                let
                    d =
                        drop + step * toFloat k
                in
                List.map
                    (\i ->
                        let
                            u =
                                toFloat i / 8
                        in
                        polar starAxis (max star.low (star.high - (star.high - star.low) * u * 1.6)) (d + 0.0005 + (step - 0.001) * u)
                    )
                    (List.range 0 8)
            )


minuteStarTurn : State -> Float
minuteStarTurn state =
    Gear.turn Layout.rate.minute ((Going.hands state).seconds * toFloat Layout.going.vibrationsPerHour / 3600)


{-| The release lever's turn from fully dropped: the more of what its two noses
ask.
-}
leverTurn : State -> Float
leverTurn state =
    let
        lift nose axis angle outline =
            Follow.lift { pivot = pivot, pin = nose, radius = noseRadius, limit = -0.2 }
                [ List.map (Follow.spin axis angle) outline ]
    in
    min (lift noseA camAxis (Train.triggerTurn state) camOutline)
        (lift noseB starAxis (minuteStarTurn state) starOutline)


triggerWheel : Solid
triggerWheel =
    Cut (Kit.union [ Train.triggerWheel, prism (z 9.55 9.7) camOutline [] ])
        (Kit.drill (z 9.43 9.7) [ ( camAxis, 0.25 ) ])


quarterStar : Solid
quarterStar =
    Cut
        (Kit.union
            -- The teeth ride above the second zone's jumper, on a hub that
            -- sits on the minute wheel.
            [ prism (z 10.245 10.31) starOutline [], Kit.disc starAxis (z 10.2 10.31) 0.5 ]
        )
        (Kit.drill (z 10.2 10.31) [ ( starAxis, Layout.minute.staff ) ])


lever : Solid
lever =
    Cut
        (Kit.union
            [ strip (z 10.32 10.45) [ ( pivot, 0.25 ), ( noseA, 0.18 ) ]
            , strip (z 10.32 10.45) [ ( pivot, 0.25 ), ( noseB, 0.14 ) ]
            , Kit.disc pivot (z 10.32 10.45) 0.45
            , Kit.disc noseA (z 9.56 10.32) noseRadius
            , Kit.disc noseB (z 10.25 10.32) noseRadius
            ]
        )
        (Kit.drill (z 10.32 10.45) [ ( pivot, 0.2 ) ])


{-| A point `along` the lever's arm to the star and `off` to its side.
-}
beside : Float -> Float -> Point
beside along off =
    let
        ( px, py ) =
            pivot

        ( bx, by ) =
            noseB

        d =
            Follow.dist pivot noseB

        ( ux, uy ) =
            ( (bx - px) / d, (by - py) / d )
    in
    ( px + along * ux - off * uy, py + along * uy + off * ux )


{-| A leaf from its stud that presses the lever's arm down towards the star.
-}
springStud : Point
springStud =
    beside -0.6 -1.26


springTip : Point
springTip =
    beside 2 -0.36


spring : Solid
spring =
    Cut
        (Kit.union [ strip (z 10.32 10.45) [ ( springStud, 0.12 ), ( springTip, 0.06 ) ], Kit.disc springStud (z 10.32 10.45) 0.3 ])
        (Kit.drill (z 10.32 10.45) [ ( springStud, 0.15 ) ])


springTurn : Float -> Float
springTurn turn =
    Follow.angleOf springStud (Follow.spin pivot turn springTip) - Follow.angleOf springStud springTip



-- Flag and slide


window : Point
window =
    ( Layout.windows.alarmBell.x, Layout.windows.alarmBell.y )


flagPivot : Point
flagPivot =
    ( Tuple.first window, 12.3 )


{-| The flag swings this far from white to red.
-}
swing : Float
swing =
    0.6


tailLength : Float
tailLength =
    1.3


tail : Float -> Point
tail armed =
    polar flagPivot tailLength (pi / 2 - swing / 2 + swing * armed)


sector : Float -> Float -> List Point
sector from to =
    let
        arc r a b =
            List.map (\i -> polar flagPivot r (a + (b - a) * toFloat i / 8)) (List.range 0 8)
    in
    arc 4.7 from to ++ arc 2.6 to from


flag : Solid
flag =
    Cut
        (Kit.union
            [ prism (z 10.47 10.55) (sector (-pi / 2 - 1.5 * swing) (-pi / 2 + swing / 2)) []
            , strip (z 10.47 10.55) [ ( flagPivot, 0.3 ), ( polar flagPivot 2.8 (-pi / 2 - swing / 2), 0.4 ) ]
            , strip (z 10.47 10.55) [ ( flagPivot, 0.3 ), ( tail 0, 0.2 ) ]
            , Kit.disc flagPivot (z 10.47 10.55) 0.45
            , Kit.disc (tail 0) (z 10.31 10.47) 0.12
            ]
        )
        (Kit.drill (z 10.47 10.55) [ ( flagPivot, 0.2 ) ])


rodY : Float
rodY =
    Tuple.second (tail 0)


guides : List Point
guides =
    [ ( 6, rodY ), ( 9.5, rodY ) ]


travel : Float
travel =
    Tuple.first (tail 0) - Tuple.first (tail 1)


{-| The slide: a slot for the flag's pin at one end, two slots on its guide
pins.
-}
rod : Solid
rod =
    let
        level =
            z 10.31 10.43

        x =
            Tuple.first (tail 0)

        slot cx reach half width =
            List.map (\i -> polar ( cx + reach, rodY ) width (-pi / 2 + pi * toFloat i / 8)) (List.range 0 8)
                ++ List.map (\i -> polar ( cx - half, rodY ) width (pi / 2 + pi * toFloat i / 8)) (List.range 0 8)
    in
    Kit.prism level
        { outline = [ ( x - 0.4, rodY - 0.35 ), ( 12, rodY - 0.35 ), ( 12, rodY + 0.35 ), ( x - 0.4, rodY + 0.35 ) ]
        , windows =
            [ [ ( x - 0.121, rodY - 0.13 ), ( x + 0.121, rodY - 0.13 ), ( x + 0.121, rodY + 0.2 ), ( x - 0.121, rodY + 0.2 ) ] ]
                ++ List.map (\( g, _ ) -> slot g travel 0 0.16) guides
        , holes = []
        }


guidePin : Point -> Solid
guidePin at =
    Kit.union [ Kit.disc at (z 8.1 10.31) 0.3, Kit.disc at (z 10.31 10.43) 0.15, Kit.disc at (z 10.43 10.5) 0.3 ]


white : Int
white =
    0x00F2F1EA


red : Int
red =
    0x00C4202A


part : String -> String -> Finish -> Part.Evidence -> Solid -> Part
part id name finish evidence solid =
    Part.new { id = id, name = name, finish = finish, evidence = evidence } solid


parts : List Part
parts =
    [ part "alarm-trigger-wheel" "24-hour trigger wheel and cam" Brass (patent "trigger wheel 24 of 84 teeth with trigger cam 27; profile ours") triggerWheel
    , part "alarm-trigger-post" "Trigger wheel stud" Steel (ours "") (Kit.disc camAxis (z 8.1 9.72) 0.25)
    , part "alarm-quarter-star" "Quarter star on the minute wheel" Steel (patent "a nut with four notches at minutes 14, 29, 44, 59; here twelve teeth on the minute wheel, dropping at 13, 28, 43, 58 for the manual's two minutes") quarterStar
    , part "alarm-release-lever" "Release lever" Steel (patent "finger 77 and tooth 36 as one lever with two noses; shape ours") lever
    , part "alarm-release-post" "Release lever post" Steel (ours "") (Kit.disc pivot (z 8.1 10.45) 0.2)
    , part "alarm-release-spring" "Release lever spring" Steel (ours "") spring
    , part "alarm-release-spring-stud" "Release spring stud" Steel (ours "") (Kit.disc springStud (z 8.1 10.45) 0.15)
    , part "alarm-flag" "Bell window flag" (Lacquer white) (patent "flag 32 in window 34") flag
        |> Part.printed
            { face = TimeFace
            , marks = [ Fill { points = sector (-pi / 2 - 1.5 * swing) (-pi / 2 - swing / 2), ink = red } ]
            }
    , part "alarm-flag-post" "Flag post" Steel (ours "") (Kit.disc flagPivot (z 8.1 10.55) 0.2)
    , part "alarm-slide" "Arming slide from the pusher" Steel (ours "route from the pusher at 2 o'clock; its button's drop to this level is not modelled") rod
    ]
        ++ List.indexedMap (\i at -> part ("alarm-slide-pin-" ++ String.fromInt (i + 1)) "Slide guide pin" Steel (ours "") (guidePin at)) guides


pose : State -> List ( String, Pose )
pose state =
    let
        armed =
            if state.alarm.armed then
                1

            else
                0

        turn =
            leverTurn state
    in
    [ ( "alarm-trigger-wheel", Pose.turn camAxis (Train.triggerTurn state) )
    , ( "alarm-quarter-star", Pose.turn starAxis (minuteStarTurn state) )
    , ( "alarm-release-lever", Pose.turn pivot turn )
    , ( "alarm-release-spring", Pose.turn springStud (springTurn turn) )
    , ( "alarm-flag", Pose.turn flagPivot (swing * armed) )
    , ( "alarm-slide", Pose.move (-travel * armed) 0 0 )
    ]
