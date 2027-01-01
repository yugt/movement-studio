module Astro.Calendar.Lever exposing (camOutline, dateClick, dayClick, feelerGap, leverAngle, monthPhase, pinGap, unit)

{-| The midnight arbor, the grand lever and the programme cam (all inferred).

The hour wheel (60, two turns a day) turns a wheel of 40 whose pinion drives, through an idler, the midnight arbor once
a day. A 120-tooth wheel as on a usual 24-hour arbor has no room between the disc arbors. From about 22:00 the finger
of that arbor presses the tail of the grand lever and lifts its nose from the cam. During the last minute before
midnight the stars move, and the cam with them; a few minutes after midnight the finger leaves the tail and the nose
drops into the sector of the new day. How deep it falls sets how far the click reaches (`Program.step`).

-}

import Astro.Calendar.Follower as Follower
import Astro.Calendar.Kit as Kit exposing (..)
import Astro.Calendar.Program as Program
import Finish
import Gear exposing (Point)
import Model exposing (State)



-- Grand lever: radians from the pose in which the nose rests on a 31-day sector, positive into the cam


noseRadius : Float
noseRadius =
    0.07


{-| Pivot to nose, on the tangent to the 30-day sector.
-}
reach : Float
reach =
    sqrt (distance leverPivot cam ^ 2 - 1.8 ^ 2)


restingAt : Float -> Float
restingAt radius =
    let
        d =
            distance leverPivot cam

        r =
            radius + noseRadius
    in
    bearing leverPivot cam - acos ((reach * reach + d * d - r * r) / (2 * reach * d))


nose31 : Float
nose31 =
    restingAt 2


noseAt : Float -> Point
noseAt angle =
    Gear.pointAt leverPivot reach (nose31 + angle)


{-| Direction from the cam to the nose: the same within a tenth of a degree for every sector.
-}
nib : Float
nib =
    bearing cam (noseAt (restingAt 1.7 - nose31))


tailEnd : Point
tailEnd =
    ( -3.71, 4.99 )


pinRadius : Float
pinRadius =
    0.2


tailHalf : Float
tailHalf =
    0.14


pinReach : Float
pinReach =
    2.55


{-| The finger of the midnight arbor at day number `t`.
-}
pin : Float -> Point
pin t =
    Gear.pointAt midnight pinReach (degrees 41.3 + 2 * pi * (t - toFloat (floor t)))


{-| Gap between the finger's end and the lever's tail.
-}
pinGap : Float -> State -> Float
pinGap angle s =
    Follower.clearance [ leverPivot, Follower.rotate leverPivot angle tailEnd ] ( pin s.civil, pinRadius ) - tailHalf


{-| How far towards the cam the finger lets the lever come: rising from fully lifted, the first angle at which the
tail meets it.
-}
allowed : State -> Float
allowed s =
    let
        free a =
            pinGap a s >= 0

        bisect low high n =
            if n == 0 then
                low

            else if free ((low + high) / 2) then
                bisect ((low + high) / 2) high (n - 1)

            else
                bisect low ((low + high) / 2) (n - 1)

        rise a =
            if a >= 0.2 then
                0.2

            else if free (a + 0.01) then
                rise (a + 0.01)

            else
                bisect a (a + 0.01) 8
    in
    rise -0.4


{-| The lever stands on the cam (spring) unless the finger holds it off.
-}
leverAngle : State -> Float
leverAngle s =
    let
        on n =
            restingAt (Program.camRadius (Program.programme n)) - nose31

        resting =
            if progress s > 0 then
                min (on (dayNumber s)) (on (dayNumber s + 1))

            else
                on (dayNumber s)
    in
    min resting (allowed s)


restAngle : Float
restAngle =
    leverAngle Model.rest


{-| A point given for angle 0, where it is in the modelled pose.
-}
atRest : Point -> Point
atRest =
    Follower.rotate leverPivot restAngle


dateClick : Point
dateClick =
    ( -1.6, 6.4 )


dayClick : Point
dayClick =
    ( -3.3, 8.3 )



-- Programme cam: CCW one forty-eighth a month


camTurn : State -> Float
camTurn =
    starTurn 1 48 Program.programme


{-| The outline in the modelled pose: sector `p` comes under the nose when the programme stands at `p`.
-}
camOutline : List Point
camOutline =
    let
        now =
            Program.programme restDay

        step =
            2 * pi / 48

        sector i =
            let
                radius =
                    Program.camRadius (modBy 48 (now + i))

                middle =
                    nib - toFloat i * step
            in
            List.map (\k -> Gear.pointAt cam radius (middle + step * (toFloat k / 4 - 0.5)))
                (List.range 0 4)
    in
    List.concatMap sector (List.reverse (List.range 0 47))


{-| Gap between the lever's nose and the cam.
-}
feelerGap : Float -> State -> Float
feelerGap angle s =
    Follower.clearance (List.map (Follower.rotate cam (camTurn s)) camOutline) ( noseAt angle, noseRadius )



-- Gears


{-| Of the 24-hour drive on the hour wheel, as `Astro.Civil` cuts it.
-}
hourPhase : Float
hourPhase =
    0


idlerPhase : Float
idlerPhase =
    Gear.meshPhase { at = ( 0, 0 ), teeth = 60, phase = hourPhase } { at = idlerAxis, teeth = 40 }


transfer : Point
transfer =
    between idlerAxis 1.1 midnight 2.1 -1


monthPhase : Float
monthPhase =
    Gear.meshPhase { at = cam, teeth = 48, phase = 0 } { at = month, teeth = 12 }


unit : Unit
unit =
    let
        elbow =
            Gear.pointAt cam (distance cam (noseAt restAngle) + 0.8) (bearing cam (noseAt restAngle))

        arm path =
            Gear.lever { path = path, bores = [ ( leverPivot, 0.12 ) ], z = 9.4, height = 0.12 }

        post at =
            tube (atRest at) 9.0 9.42 0.11 0

        lever =
            union
                [ arm [ ( leverPivot, 0.6 ), ( Gear.pointAt elbow 1.2 (bearing elbow leverPivot), 0.3 ), ( elbow, 2 * noseRadius ), ( noseAt restAngle, 2 * noseRadius ) ]
                , arm [ ( leverPivot, 0.55 ), ( atRest tailEnd, 2 * tailHalf ) ]
                , arm [ ( leverPivot, 0.55 ), ( atRest dateClick, 0.4 ) ]
                , arm [ ( atRest dateClick, 0.35 ), ( atRest dayClick, 0.3 ) ]
                , post dateClick
                , post dayClick
                ]

        -- presses the tail down, which turns the nose into the cam
        spring =
            let
                along =
                    Gear.pointAt leverPivot 2.2 (bearing leverPivot (atRest tailEnd))

                contact =
                    Gear.pointAt along 0.27 (bearing leverPivot (atRest tailEnd) - pi / 2)

                anchor =
                    ( -3.4, 6.2 )
            in
            ( anchor, Gear.lever { path = [ ( anchor, 0.32 ), ( contact, 0.08 ) ], bores = [ ( anchor, 0.1 ) ], z = 9.4, height = thick } )

        screw id label at z =
            part id label Finish.blued z (Gear.screw { at = at, z = z, side = 1, head = 0.25, shank = 0.1, length = z - foot, slot = 0.4 })

        pinion at z leaves module_ phase =
            Gear.pinion { at = at, z = z, height = thick, leaves = leaves, module_ = module_, phase = phase, bore = 0 }

        transferPhase =
            Gear.meshPhase { at = idlerAxis, teeth = 10, phase = 0 } { at = transfer, teeth = 12 }

        midnightPhase =
            Gear.meshPhase { at = transfer, teeth = 12, phase = transferPhase } { at = midnight, teeth = 30 }

        restPin =
            bearing midnight (pin Model.rest.civil)

        daily k s =
            2 * pi * k * elapsed s

        parts =
            [ part "grand-lever" "grand lever with its nose, tail and click posts" Finish.steel 9.4 lever
            , part "grand-lever-spring" "grand lever spring" Finish.steel 9.4 (Tuple.second spring)
            , screw "grand-lever-screw" "grand lever screw" leverPivot 9.52
            , screw "grand-lever-spring-screw" "grand lever spring screw" (Tuple.first spring) 9.5
            , part "idler" "24-hour reduction wheel of 40 with its pinion" Finish.brushedGold 9.2 <|
                union
                    [ tube idlerAxis 8.63 9.35 0.16 studBore
                    , Gear.pinion { at = idlerAxis, z = 8.76, height = thick, leaves = 10, module_ = 0.1, phase = 0, bore = studBore }
                    , Gear.wheel { at = idlerAxis, z = 9.1, height = 0.25, teeth = 40, module_ = 0.1, phase = idlerPhase, bore = 0.14, arms = 5 }
                    ]
            , part "transfer" "midnight arbor transfer wheel" Finish.brushedGold 8.76 <|
                union [ tube transfer 8.63 (8.76 + thick) 0.15 studBore, wheelSolid transfer 8.76 12 0.1 transferPhase 0.13 ]
            , part "midnight" "midnight arbor: wheel of 30, moon pinion and lifting finger" Finish.steel 8.76 <|
                union
                    [ tube midnight 8.63 9.52 0.16 studBore
                    , Gear.pinion { at = midnight, z = 8.64, height = thick, leaves = 10, module_ = 0.1, phase = 0, bore = studBore }
                    , wheelSolid midnight 8.76 30 0.1 midnightPhase 0.13
                    , Gear.lever { path = [ ( midnight, 0.4 ), ( pin Model.rest.civil, 2 * pinRadius ) ], bores = [ ( midnight, 0.13 ) ], z = 9.4, height = 0.12 }
                    ]
            , part "midnight-stud" "midnight wheel stud" Finish.steel 8.76 (stud midnight 9.52)
            , part "idler-stud" "24-hour wheel stud" Finish.steel 8.76 (stud idlerAxis 9.35)
            , part "transfer-stud" "transfer wheel stud" Finish.steel 8.76 (stud transfer (8.76 + thick))
            , part "cam" "48-month programme cam on its wheel of 48" Finish.steel 9.4 <|
                union
                    [ shaft cam [ ( foot, 0.22 ), ( head, 0 ) ]
                    , wheelSolid cam 8.88 48 0.15 0 0.2
                    , Gear.plate { outline = camOutline, holes = [], bores = [ ( cam, 0.2 ) ], z = 9.4, height = 0.12 }
                    ]
            ]
    in
    { parts = parts
    , poses =
        \s ->
            let
                lifted =
                    leverAngle s - restAngle
            in
            [ turning "grand-lever" leverPivot lifted
            , turning "grand-lever-spring" (Tuple.first spring) (lifted * 0.7)
            , turning "idler" idlerAxis (daily 3 s)
            , turning "transfer" transfer (daily -2.5 s)
            , turning "midnight" midnight (daily 1 s)
            , turning "cam" cam (camTurn s)
            ]
    , pivots =
        pivotPair "cam" cam 0.22
            ++ [ pivot "midnight-stud" midnight foot -1 studBore False
               , pivot "idler-stud" idlerAxis foot -1 studBore False
               , pivot "transfer-stud" transfer foot -1 studBore False
               , pivot "grand-lever" leverPivot foot -1 0.1 False
               , pivot "grand-lever-spring" (Tuple.first spring) foot -1 0.1 False
               ]
    , wheels =
        [ gear "idler-wheel" "idler" idlerAxis 40 0.1 9.1
        , gear "idler-pinion" "idler" idlerAxis 10 0.1 8.76
        , gear "transfer-wheel" "transfer" transfer 12 0.1 8.76
        , gear "midnight-wheel" "midnight" midnight 30 0.1 8.76
        , gear "cam-wheel" "cam" cam 48 0.15 8.88
        , gear "month-pinion" "month" month 12 0.15 8.88
        ]
    , meshes =
        [ ( "civil-hour-drive", "astro.cal-idler-wheel" ), mesh "idler-pinion" "transfer-wheel", mesh "transfer-wheel" "midnight-wheel", mesh "month-pinion" "cam-wheel" ]
    }
