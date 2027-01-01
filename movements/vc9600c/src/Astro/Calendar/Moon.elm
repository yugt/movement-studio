module Astro.Calendar.Moon exposing (discAngle, unit)

{-| Moon and tide (inferred). A pinion of 10 on the midnight arbor (a turn a day) drives 35, a pinion of 12 drives 24,
and a pinion of 16 drives the moon wheel of 135: 16/945 turn a day, so the disc with its two moons turns once in
59.0625 days, a lunation of 29.53125 days, one day wrong in 122 years as the maker claims. The tide ring is on the
same arbor.
-}

import Astro.Calendar.Kit as Kit exposing (..)
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Model exposing (State)
import Show


{-| Turns a day of the moon arbor.
-}
rate : Float
rate =
    16 / 945


{-| Degrees clockwise of the moon and tide discs, on the scale of Exterior.Discs.
-}
discAngle : State -> Float
discAngle s =
    Show.moon Model.rest + 360 * rate * elapsed s


second : Point
second =
    Gear.pointAt moon (0.075 * (16 + 135) / 2) (degrees 84)


first : Point
first =
    between midnight 2.25 second 1.98 1


unit : Unit
unit =
    let
        angle k s =
            2 * pi * k * elapsed s

        pinionPhase =
            0

        firstPhase =
            Gear.meshPhase { at = midnight, teeth = 10, phase = pinionPhase } { at = first, teeth = 35 }

        secondPhase =
            Gear.meshPhase { at = first, teeth = 12, phase = 0 } { at = second, teeth = 24 }

        moonPhase =
            Gear.meshPhase { at = second, teeth = 16, phase = 0 } { at = moon, teeth = 135 }

        pin at z teeth module_ phase =
            Gear.pinion { at = at, z = z, height = thick, leaves = teeth, module_ = module_, phase = phase, bore = 0 }

        parts =
            [ part "moon-first" "moon train first wheel" Finish.brushedGold 8.88 <|
                union
                    [ tube first 8.63 9.0 0.14 studBore
                    , wheelSolid first 8.64 35 0.1 firstPhase 0.12
                    , Gear.pinion { at = first, z = 8.88, height = thick, leaves = 12, module_ = 0.11, phase = 0, bore = studBore }
                    ]
            , part "moon-first-stud" "moon train first wheel stud" Finish.steel 8.88 (stud first 9.0)
            , part "moon-second" "moon train second wheel" Finish.brushedGold 9.56 <|
                union
                    [ shaft second [ ( foot, 0.12 ), ( head, 0 ) ]
                    , wheelSolid second 8.88 24 0.11 secondPhase 0.1
                    , pin second 9.56 16 0.075 0
                    ]
            , part "moon-wheel" "moon wheel of 135 teeth on its arbor" Finish.brushedGold 9.6 <|
                union
                    [ shaft moon [ ( foot, 0.25 ), ( (discSpec "moon").z, (discSpec "moon").inner ), ( (discSpec "moon").z + (discSpec "moon").height, 0 ) ]
                    , wheelSolid moon 9.56 135 0.075 moonPhase 0.23
                    ]
            , discPart "moon" "moon disc" Finish.black (discRing "moon")
            , discPart "tide" "tide ring" Finish.white tideRing
            ]

        tideRing =
            let
                arm i =
                    let
                        a =
                            degrees (30 + 120 * toFloat i)
                    in
                    [ Gear.lever { path = [ ( moon, 0.9 ), ( Gear.pointAt moon 4.8 a, 0.3 ) ], bores = [ ( moon, 0.25 ) ], z = 10.42, height = 0.08 }
                    , tube (Gear.pointAt moon 4.8 a) 10.44 ((discSpec "tide").z + 0.05) 0.12 0
                    ]
            in
            union (discRing "tide" :: List.concatMap arm (List.range 0 2))
    in
    { parts = parts
    , poses =
        \s ->
            let
                moonTurn =
                    angle -rate s
            in
            [ turning "moon-first" first (angle (-10 / 35) s)
            , turning "moon-second" second (angle (1 / 7) s)
            , turning "moon-wheel" moon moonTurn
            , ( "astro.disc-moon", Model.turn moon moonTurn )
            , ( "astro.disc-tide", Model.turn moon moonTurn )
            ]
    , pivots =
        pivot "moon-first-stud" first foot -1 studBore False
            :: pivotPair "moon-second" second 0.12
            ++ pivotPair "moon" moon 0.25
    , wheels =
        [ gear "moon-drive" "midnight" midnight 10 0.1 8.64
        , gear "moon-a" "moon-first" first 35 0.1 8.64
        , gear "moon-b" "moon-first" first 12 0.11 8.88
        , gear "moon-c" "moon-second" second 24 0.11 8.88
        , gear "moon-d" "moon-second" second 16 0.075 9.56
        , gear "moon-e" "moon-wheel" moon 135 0.075 9.56
        ]
    , meshes = [ mesh "moon-drive" "moon-a", mesh "moon-b" "moon-c", mesh "moon-d" "moon-e" ]
    }
