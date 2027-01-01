module Keyless.Winding exposing (barRoom, goingRoom, parts, poses, strikeRoom)

{-| The winding work under the barrels. The crown wheel lies under the winding
pinion and drives two idlers on a rocking bar, which leans to the side the crown
turns: clockwise to the going barrels' ratchet, counterclockwise to the
strikework's, each through one wheel. All of it stands on a small bridge let
into the going barrel bridge.
-}

import Cad.Solid exposing (Solid(..))
import Going.Follow as Follow
import Keyless.Gears as Gears
import Keyless.Plan as Plan
import Kit exposing (Point, polar, span)
import Kit.Lever
import Layout exposing (Span)
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State exposing (State)


ours : String -> Part.Evidence
ours =
    Part.inferred


official : String -> Part.Evidence
official =
    Part.evidence Part.Official "M63"


bridgeZ : Span
bridgeZ =
    span 3.2 3.4


barZ : Span
barZ =
    span 3.4 3.56


wheelZ : Span
wheelZ =
    span 3.6 3.9


plate : Float
plate =
    7.3



-- Bridge


crownPillar : Point
crownPillar =
    ( 17.45, 3.15 )


bridgeArms : List (List ( Point, Float ))
bridgeArms =
    [ [ ( Plan.risingAxis, 0.6 ), ( Plan.handAxis, 0.6 ), ( ( 11.4, -0.3 ), 0.5 ), ( Plan.crownAxis, 0.7 ) ]
    , [ ( Plan.crownAxis, 0.6 ), ( crownPillar, 0.6 ) ]
    ]


bridge : Solid
bridge =
    Cut
        (Kit.union
            (List.map (\path -> Kit.Lever.lever bridgeZ { path = path, bosses = [], holes = [] }) bridgeArms
                ++ [ Kit.disc crownPillar (span 3.4 plate) 0.4 ]
            )
        )
        [ Kit.disc Plan.risingAxis (span 3.1 3.5) 0.26 ]


{-| A stud from a floor up through a wheel's bore, with a head over it.
-}
stud : Point -> Float -> Solid
stud at from =
    Kit.arbor at
        [ { radius = 0.2, from = from, to = wheelZ.high }
        , { radius = 0.34, from = wheelZ.high, to = 3.98 }
        ]


wheel : Point -> Int -> Float -> Solid
wheel at teeth phase =
    Gears.spur { at = at, teeth = teeth, mate = 14, mod = Plan.spurModule, phase = phase, z = wheelZ, bore = 0.2 }


crownWheel : Solid
crownWheel =
    Kit.union
        [ wheel Plan.crownAxis Plan.crownTeeth Plan.crownPhase
        , Gears.face { at = Plan.crownAxis, contact = pi, from = wheelZ.high, to = 4.12 }
        ]


crownStud : Solid
crownStud =
    Kit.arbor Plan.crownAxis
        [ { radius = 0.2, from = bridgeZ.high, to = 4.08 }
        , { radius = 0.34, from = 4.08, to = 4.14 }
        ]



-- Rocking bar


bar : Solid
bar =
    Cut
        (Kit.union
            [ Kit.Lever.lever barZ
                { path = [ ( swung Plan.rock Plan.goingEngaged, 0.3 ), ( Plan.crownAxis, 0.55 ), ( swung -Plan.rock Plan.strikeEngaged, 0.3 ) ]
                , bosses = [ ( Plan.crownAxis, 0.55 ) ]
                , holes = []
                }
            , stud (swung Plan.rock Plan.goingEngaged) barZ.low
            , stud (swung -Plan.rock Plan.strikeEngaged) barZ.low
            ]
        )
        [ Kit.disc Plan.crownAxis (span 3.3 3.7) 0.2 ]



-- The strike side's ratchet and click


strikeRatchet : Solid
strikeRatchet =
    -- loose round the date output's sleeve, with a collar up to the barrels' floor
    Kit.union
        [ Gears.spur { at = Plan.strikeRatchet, teeth = Plan.strikeRatchetTeeth, mate = 14, mod = Plan.spurModule, phase = Plan.strikeRatchetPhase, z = wheelZ, bore = 0.8 }
        , Kit.tube Plan.strikeRatchet (span 3.86 3.92) 1.4 0.8
        ]


around : Float -> Float -> Point -> Point
around r bearing from =
    polar from r (degrees bearing)


clickPivot : Point
clickPivot =
    around 3.51 119 Plan.strikeRatchet


nose : Float -> Point
nose swing =
    polar clickPivot 1.9 (degrees -163 + swing)


click : Solid
click =
    Kit.Lever.lever wheelZ
        { path = [ ( clickPivot, 0.28 ), ( around 1 -175 clickPivot, 0.15 ), ( around 1.6 -166 clickPivot, 0.08 ), ( nose 0, 0.1 ) ]
        , bosses = [ ( clickPivot, 0.38 ) ]
        , holes = [ ( clickPivot, 0.18 ) ]
        }


{-| The click rides the ratchet, pressed in until its nose is on the teeth.
-}
clickSwing : Float -> Float
clickSwing turn =
    let
        ( cx, cy ) =
            Plan.strikeRatchet

        about ( x, y ) =
            Kit.add ( cx, cy ) (Kit.rotate turn ( x - cx, y - cy ))

        outline =
            List.map about (Gears.outline { at = Plan.strikeRatchet, teeth = Plan.strikeRatchetTeeth, mate = 14, mod = Plan.spurModule, phase = Plan.strikeRatchetPhase })

        towards =
            if Plan.distance (nose 0.2) Plan.strikeRatchet < Plan.distance (nose -0.2) Plan.strikeRatchet then
                1

            else
                -1
    in
    towards
        * Follow.settle { free = -0.45, deep = 0.25 }
            (\s -> Follow.clearance outline (nose (towards * s)) 0.12)


springFoot : Point
springFoot =
    around 2.2 156 clickPivot


{-| On the back of the click near its pivot.
-}
springTouch : Point
springTouch =
    around 0.285 95 (around 0.7 -175 clickPivot)


clickSpring : Solid
clickSpring =
    Kit.union
        [ Kit.Lever.lever (span 3.65 3.9)
            { path = [ ( springFoot, 0.08 ), ( around 1.4 159 clickPivot, 0.06 ), ( springTouch, 0.06 ) ]
            , bosses = [ ( springFoot, 0.2 ) ]
            , holes = []
            }
        , Kit.disc springFoot (span 3.56 3.9) 0.15
        ]


{-| The spring turns about its stud to stay on the click.
-}
springSwing : Float -> Float
springSwing swing =
    swing * Plan.distance clickPivot springTouch / Plan.distance springFoot springTouch


clickPost : Solid
clickPost =
    Kit.arbor clickPivot [ { radius = 0.18, from = 3.56, to = 3.91 } ]



-- Room in the bridges of the barrels


room : Span -> Point -> Float -> Solid
room z at r =
    Kit.disc at z r


tip : Int -> Float
tip teeth =
    Plan.spurModule * toFloat (teeth + 2) / 2


barSweep : List Solid
barSweep =
    List.concatMap
        (\lean ->
            List.map
                (\end ->
                    Kit.Lever.lever (span 3.1 4.2)
                        { path = [ ( Plan.crownAxis, 0.65 ), ( swung lean end, 0.45 ) ], bosses = [], holes = [] }
                )
                [ swung Plan.rock Plan.goingEngaged, swung -Plan.rock Plan.strikeEngaged ]
        )
        [ -Plan.rock, 0, Plan.rock ]


swung : Float -> Point -> Point
swung angle ( x, y ) =
    let
        ( cx, cy ) =
            Plan.crownAxis
    in
    Kit.add ( cx, cy ) (Kit.rotate angle ( x - cx, y - cy ))


{-| What the winding work takes out of the going barrel bridge and the train
bridge: everything through where the small bridge runs, and the wheels' depth
over a floor elsewhere.
-}
barRoom : List Solid
barRoom =
    List.map
        (\path ->
            Kit.Lever.lever (span 3.1 4.2)
                { path = List.map (Tuple.mapSecond ((+) 0.06)) path, bosses = [], holes = [] }
        )
        bridgeArms
        ++ barSweep
        ++ [ room (span 3.1 4.2) Plan.crownAxis (tip Plan.crownTeeth + 0.12)
           , room (span 3.1 4.2) Plan.handAxis (tip Plan.handTeeth + 0.12)
           , room (span 3.1 4.2) Plan.risingAxis (tip Plan.risingTeeth + 0.12)
           , room (span 3.1 4.2) (swung Plan.rock Plan.goingEngaged) (tip Plan.idlerTeeth + 0.12)
           ]


goingRoom : List Solid
goingRoom =
    barRoom
        ++ [ room (span 3.55 4.2) Plan.goingIdler (tip Plan.goingIdlerTeeth + 0.12)
           , room (span 3.55 4.2) Plan.goingEngaged (tip Plan.idlerTeeth + 0.3)
           ]


{-| And out of the strikework's barrel bridge, over a floor.
-}
strikeRoom : List Solid
strikeRoom =
    [ room (span 3.56 3.96) Plan.strikeRatchet (tip Plan.strikeRatchetTeeth + 0.12)
    , room (span 3.56 3.99) Plan.strikeIdler (tip Plan.strikeIdlerTeeth + 0.12)
    , room (span 3.56 3.99) clickPivot 0.5
    , room (span 3.54 3.96) springFoot 0.25
    , Kit.Lever.lever (span 3.56 3.96) { path = [ ( clickPivot, 0.45 ), ( nose 0, 0.35 ) ], bosses = [], holes = [] }
    , Kit.Lever.lever (span 3.56 3.96) { path = [ ( springFoot, 0.25 ), ( springTouch, 0.25 ) ], bosses = [], holes = [] }
    ]



-- Parts and poses


part : String -> String -> Finish -> Part.Evidence -> Solid -> Part
part id name finish evidence solid =
    Part.new { id = id, name = name, finish = finish, evidence = evidence } solid


parts : List Part
parts =
    [ part "keyless-bridge" "Winding bridge" Nickel (ours "") bridge
    , part "keyless-crown-stud" "Crown wheel stud" Steel (ours "") crownStud
    , part "keyless-rocker" "Rocking bar of the winding idlers" Steel (ours "one crown, two barrel pairs") bar
        |> Part.at (Pose.turn Plan.crownAxis -Plan.rock)
    , part "keyless-crown-wheel" "Crown wheel" Steel (ours "22 face teeth under the winding pinion and 28 spur teeth") crownWheel
    , part "keyless-idler-going" "Rocking idler, going side" Steel (ours "") (wheel Plan.goingEngaged Plan.idlerTeeth Plan.goingRockerPhase)
    , part "keyless-idler-strike" "Rocking idler, strikework side" Steel (ours "") (wheel Plan.strikeEngaged Plan.idlerTeeth Plan.strikeRockerPhase)
        |> Part.at strikeIdlerStart
    , part "keyless-going-wheel" "Winding wheel, going barrels" Steel (ours "") (wheel Plan.goingIdler Plan.goingIdlerTeeth Plan.goingIdlerPhase)
    , part "keyless-going-wheel-stud" "Winding wheel stud, going side" Steel (ours "") (stud Plan.goingIdler 3.55)
    , part "keyless-strike-wheel" "Winding wheel, strikework barrels" Steel (official "the crown winds the strikework counterclockwise; the train is ours") (wheel Plan.strikeIdler Plan.strikeIdlerTeeth Plan.strikeIdlerPhase)
    , part "keyless-strike-wheel-stud" "Winding wheel stud, strikework side" Steel (ours "") (Kit.arbor Plan.strikeIdler [ { radius = 0.2, from = 3.56, to = 3.9 }, { radius = 0.3, from = 3.9, to = 3.915 } ])
    , part "keyless-strike-ratchet" "Ratchet wheel, strikework barrels" Steel (ours "teeth and module") strikeRatchet
        |> Part.on Layout.strikeBarrel.id
    , part "keyless-strike-click" "Click, strikework ratchet" Steel (ours "shape") click |> Part.at (Pose.turn clickPivot (clickSwing 0))
    , part "keyless-strike-click-spring" "Click spring, strikework" Steel (ours "shape") clickSpring |> Part.at (Pose.turn springFoot (springSwing (clickSwing 0)))
    , part "keyless-strike-click-post" "Click post, strikework" Steel (ours "") clickPost
    ]


{-| The strikework's idler, carried out of mesh with the rocker leaning to the
going side.
-}
strikeIdlerStart : Pose
strikeIdlerStart =
    Pose.turn Plan.strikeEngaged (-2 * Plan.rock * toFloat Plan.crownTeeth / toFloat Plan.idlerTeeth)
        |> Pose.andThen (Pose.turn Plan.crownAxis (-2 * Plan.rock))


poses : State -> List ( String, Pose )
poses state =
    let
        going =
            Plan.goingRatchetAngle state

        strike =
            Plan.strikeRatchetAngle state

        crown =
            Plan.crownWheelAngle state

        lean =
            Plan.barAngle state

        ratio a b =
            toFloat a / toFloat b

        -- An idler rolls on the crown wheel as the bar carries it round.
        idler at engaged =
            let
                orbit =
                    lean - engaged

                spin =
                    -crown * ratio Plan.crownTeeth Plan.idlerTeeth + orbit * ratio Plan.crownTeeth Plan.idlerTeeth
            in
            Pose.turn at spin |> Pose.andThen (Pose.turn Plan.crownAxis orbit)

        swing =
            clickSwing strike
    in
    [ ( "keyless-crown-wheel", Pose.turn Plan.crownAxis crown )
    , ( "keyless-rocker", Pose.turn Plan.crownAxis (lean + Plan.rock) )
    , ( "keyless-idler-going", idler Plan.goingEngaged -Plan.rock )
    , ( "keyless-idler-strike"
      , Pose.turn (swung (-2 * Plan.rock) Plan.strikeEngaged) ((lean + Plan.rock) * ratio Plan.crownTeeth Plan.idlerTeeth - crown * ratio Plan.crownTeeth Plan.idlerTeeth)
            |> Pose.andThen (Pose.turn Plan.crownAxis (lean + Plan.rock))
      )
    , ( "keyless-going-wheel", Pose.turn Plan.goingIdler (-going * ratio Plan.ratchetTeeth Plan.goingIdlerTeeth) )
    , ( "keyless-strike-wheel", Pose.turn Plan.strikeIdler (-strike * ratio Plan.strikeRatchetTeeth Plan.strikeIdlerTeeth) )
    , ( "keyless-strike-ratchet", Pose.turn Plan.strikeRatchet strike )
    , ( "keyless-strike-click", Pose.turn clickPivot (swing - clickSwing 0) )
    , ( "keyless-strike-click-spring", Pose.turn springFoot (springSwing swing - springSwing (clickSwing 0)) )
    ]
