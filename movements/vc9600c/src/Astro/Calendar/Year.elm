module Astro.Calendar.Year exposing (digitDegrees, idlerAxis, unit)

{-| The four-digit year (inferred; nested coaxial pipes after the idea of CH714670B1, which is not this watch).

Four rings about one axis show one digit each in one window. Each ring stands on a pipe with its 10-tooth wheel, the
innermost (units) longest, and rises to the ring on arms above the pipes outside it. A finger on the month arbor turns
the units through an idler once a year; a finger on each pipe turns the next through a carry arbor when it passes 9.

-}

import Astro.Calendar.Kit as Kit exposing (..)
import Astro.Calendar.Program as Program
import Finish
import Gear exposing (Point)
import Model exposing (State)


type alias Figure =
    { name : String
    , place : Int
    , radius : Float
    , inner : Float
    , outer : Float
    , wheelZ : Float
    , top : Float
    , carry : Float
    , arm : Float
    , noseArm : Float
    , lead : Float
    }


figures : List Figure
figures =
    [ Figure "units" 1 1.92 0.17 0.27 8.76 9.94 -48 0 1.4 0
    , Figure "tens" 10 2.44 0.29 0.39 9.0 9.865 40 40 1.4 8
    , Figure "hundreds" 100 2.96 0.41 0.51 9.24 9.79 90 90 1.4 -6
    , Figure "thousands" 1000 3.48 0.53 0.63 9.48 9.715 170 110 1.4 -2
    ]


{-| Degrees clockwise of a year ring.
-}
digitDegrees : Int -> State -> Float
digitDegrees place s =
    36 * stepped 10 (Program.digit place) s


carryAxis : Figure -> Point
carryAxis f =
    Gear.pointAt yearAxis 2 (degrees f.carry)


{-| Where the month arbor's yearly finger works.
-}
idlerAxis : Point
idlerAxis =
    Gear.pointAt yearAxis 2 (degrees -48)


{-| The wheel that drives each figure: the idler from the month finger, or a carry arbor.
-}
driver : Figure -> Unit
driver f =
    let
        at =
            carryAxis f

        name =
            f.name ++ "-drive"

        phase =
            Gear.meshPhase { at = yearAxis, teeth = 10, phase = degrees 90 } { at = at, teeth = 10 }

        position =
            Program.digit f.place

        turn =
            starTurn 1 10 position

        pinion =
            Gear.pinion { at = at, z = f.wheelZ, height = thick, leaves = 10, module_ = 0.2, phase = phase, bore = studBore }

        hub =
            tube at 8.63 (f.wheelZ + thick) 0.16 studBore

        -- The units' idler is one wheel; a carry arbor has a star below its pinion, on the finger's level.
        ( starZ, solid, outline ) =
            if f.place == 1 then
                ( f.wheelZ
                , union [ hub, pinion ]
                , Gear.toothOutline { teeth = 10, module_ = 0.2, phase = phase } at
                )

            else
                ( f.wheelZ - 0.12
                , union
                    [ hub
                    , Gear.star { at = at, z = f.wheelZ - 0.12, height = 0.13, points = 10, tip = 1.0, root = 0.7, phase = phase, bore = studBore }
                    , pinion
                    ]
                , starOutline at 10 1.0 0.7 phase
                )

        star =
            { axis = at, outline = outline, turn = turn }

        gap k =
            phase + (toFloat k + 0.5) * degrees 36

        wanted =
            degrees f.arm

        nearest =
            List.range 0 9
                |> List.sortBy (\k -> abs (atan2 (sin (gap k - wanted)) (cos (gap k - wanted))))
                |> List.head
                |> Maybe.withDefault 0
    in
    join
        [ { empty
            | parts =
                [ part name
                    (if f.place == 1 then
                        "year idler"

                     else
                        "year " ++ f.name ++ " carry wheel"
                    )
                    Finish.steel
                    starZ
                    solid
                , part (name ++ "-stud") ("year " ++ f.name ++ " wheel stud") Finish.steel starZ (stud at (f.wheelZ + thick))
                ]
            , poses = \s -> [ turning name at (turn s) ]
            , pivots = [ pivot (name ++ "-stud") at foot -1 studBore False ]
            , wheels = [ gear (name ++ "-pinion") name at 10 0.2 f.wheelZ ]
            , meshes = [ mesh (name ++ "-pinion") ("year-" ++ f.name ++ "-wheel") ]
          }
        , jumper { name = name, label = "year " ++ f.name, star = star, angle = gap nearest, rho = 0.1, arm = f.noseArm, z = starZ, spring = True }
        ]


ring : Figure -> Maybe Figure -> Unit
ring f next =
    let
        restDigit =
            Program.digit f.place restDay

        name =
            "year-" ++ f.name

        discId =
            "astro.disc-year-" ++ String.fromInt f.place

        carryFinger =
            case next of
                Just n ->
                    [ finger yearAxis (f.wheelZ + 0.12) 1.1 (degrees (n.carry + n.lead) + (9.5 - toFloat restDigit) * degrees 36) f.inner ]

                Nothing ->
                    []

        spiderZ =
            f.top - 0.055

        arm i =
            let
                a =
                    degrees (60 + 120 * toFloat i)

                end =
                    Gear.pointAt yearAxis f.radius a
            in
            [ Gear.lever { path = [ ( yearAxis, 2.6 * f.outer ), ( end, 0.22 ) ], bores = [ ( yearAxis, f.inner ) ], z = spiderZ, height = 0.055 }
            , tube end spiderZ (discSpec ("year-" ++ String.fromInt f.place)).z 0.1 0
            ]

        turn s =
            -(degrees (digitDegrees f.place s - digitDegrees f.place Model.rest))

        solid =
            union
                ([ tube yearAxis f.wheelZ f.top f.outer f.inner
                 , wheelSolid yearAxis f.wheelZ 10 0.2 (degrees 90) f.inner
                 ]
                    ++ carryFinger
                    ++ List.concatMap arm (List.range 0 2)
                )
    in
    { empty
        | parts =
            [ part name ("year " ++ f.name ++ " pipe, wheel and arms") Finish.brushedGold f.wheelZ solid
            , discPart ("year-" ++ String.fromInt f.place) ("year " ++ f.name ++ " ring") Finish.white (discRing ("year-" ++ String.fromInt f.place))
            ]
        , poses = \s -> [ turning name yearAxis (turn s), ( discId, Model.turn yearAxis (turn s) ) ]
        , wheels = [ gear (name ++ "-wheel") name yearAxis 10 0.2 f.wheelZ ]
    }


unit : Unit
unit =
    let
        stud =
            { empty
                | parts = [ part "year-stud" "year stud" Finish.steel 9.9 (shaft yearAxis [ ( foot, 0.15 ), ( 9.95, 0 ) ]) ]
                , pivots = [ pivot "year-stud" yearAxis foot -1 0.15 False ]
            }
    in
    join (stud :: List.map2 ring figures (List.map Just (List.drop 1 figures) ++ [ Nothing ]) ++ List.map driver figures)
