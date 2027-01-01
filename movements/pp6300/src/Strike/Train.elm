module Strike.Train exposing (governorTurn, parts, pose, spread, wheelTurns)

{-| The strikework barrels with the differential between them, the train from
their drum to the strike arbor and on to the centrifugal governor, and the
governor.

The drum gives one turn for ten of the arbor. The two springs drive the carrier
of the differential. While the sonnerie draws, the other sun is held by a detent
on its wheel, `Layout.strikeDateOutput`, and the carrier turns half as far as
the drum. For the date repeater the detent is lifted: the drum stands, held by
the governed train, and that wheel turns instead, 3 degrees a lift.

-}

import Cad.Solid exposing (Solid(..))
import Kit exposing (Point, polar)
import Kit.Wheel
import Layout exposing (Arbor, Wheel)
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import Strike.Follow as Follow
import Strike.Moment exposing (Moment)
import Strike.Shape exposing (Span, arcPoints, part, post, prism, strip, z)
import Watch.Cycloid as Cycloid


inferred : String -> Part.Evidence
inferred =
    Part.inferred


official : String -> Part.Evidence
official note =
    Part.evidence Part.Official "M63" note


at : Arbor -> Point
at a =
    ( a.x, a.y )


barrelAxis : Point
barrelAxis =
    at Layout.strikeBarrel


{-| The turn of each arbor from the strike arbor's lifts.
-}
wheelTurns : Float -> { arbor : Float, drum : Float, two : Float, three : Float, four : Float, governor : Float }
wheelTurns lifts =
    let
        turn driver driven a =
            -a * toFloat driver.teeth / toFloat driven.teeth

        arbor =
            lifts * pi / 6

        two =
            turn Layout.lifterWheel Layout.strike2Pinion arbor

        three =
            turn Layout.strike2Wheel Layout.strike3Pinion two

        four =
            turn Layout.strike3Wheel Layout.strike4Pinion three
    in
    { arbor = arbor
    , drum = turn Layout.lifterPinion Layout.strikeDrum arbor
    , two = two
    , three = three
    , four = four
    , governor = turn Layout.strike4Wheel Layout.governorPinion four
    }


governorTurn : Float -> Float
governorTurn lifts =
    (wheelTurns lifts).governor



-- Barrels


{-| The two spring housings, joined by their wall.
-}
barrelBox : Solid
barrelBox =
    Kit.union
        [ Kit.tube barrelAxis (z 3.92 6.84) 5.9 5.6
        , Kit.tube barrelAxis (z 3.92 4.05) 5.7 0.78
        ]


carrier : Solid
carrier =
    Cut (Kit.tube barrelAxis (z 5.87 6.02) 5.6 0.82)
        (Kit.drill (z 5.87 6.02) (List.map (\a -> ( planetAt a, 0.2 )) planetBearings))


{-| A mainspring's coils, drawn as the ring they fill.
-}
mainspring : Float -> Solid
mainspring level =
    Kit.tube barrelAxis (z (level - 0.24) (level + 0.24)) 5.6 2.6


barrelArbor : Solid
barrelArbor =
    Kit.arbor barrelAxis
        [ { radius = 0.3, from = 3.45, to = 3.9 }
        , { radius = Layout.strikeBarrel.staff, from = 3.9, to = 7.3 }
        , { radius = 0.3, from = 7.3, to = 7.95 }
        ]


drum : Solid
drum =
    Kit.Wheel.spoked { bore = 0.8, spokes = 5, hub = 1.4, arm = 0.6, rim = 0.6 } Layout.strikeDrum



-- Differential


sunModule : Float
sunModule =
    0.12


orbit : Float
orbit =
    sunModule * 17


{-| Where the two planets of the pair stand in the carrier, meshing each other.
-}
planetBearings : List Float
planetBearings =
    [ 0, 2 * asin (sunModule * 5 / orbit) ]


planetAt : Float -> Point
planetAt a =
    polar barrelAxis orbit a


gear : Point -> Int -> Int -> Float -> List Point
gear c teeth mate phase =
    Cycloid.cadOutline (Cycloid.full teeth) (Cycloid.full mate) (sunModule * toFloat teeth / 2)
        |> List.map (Kit.rotate phase >> Kit.add c)


{-| Phases: planet A on sun 1, planet B on planet A, sun 2 on planet B.
-}
phases : { planetA : Float, planetB : Float, sun2 : Float }
phases =
    case planetBearings of
        a :: b :: _ ->
            let
                planetA =
                    Cycloid.meshPhase { line = a, phase = 0, n = 24, m = 10 }

                line =
                    case ( planetAt a, planetAt b ) of
                        ( ( ax, ay ), ( bx, by ) ) ->
                            atan2 (by - ay) (bx - ax)

                planetB =
                    Cycloid.meshPhase { line = line, phase = planetA, n = 10, m = 10 }

                sun2 =
                    b - ((planetB - b - pi) * 10 + pi) / 24
            in
            { planetA = planetA, planetB = planetB, sun2 = sun2 }

        _ ->
            { planetA = 0, planetB = 0, sun2 = 0 }


sun1 : Solid
sun1 =
    Cut
        (Kit.union
            [ prism (z 5.45 5.65) (gear barrelAxis 24 10 0) []
            , Kit.disc barrelAxis (z 5.45 7.15) 0.8
            ]
        )
        (Kit.drill (z 5.45 7.15) [ ( barrelAxis, 0.62 ) ])


heldSun : Solid
heldSun =
    let
        out =
            Layout.strikeDateOutput
    in
    Cut
        (Kit.union
            [ prism (z 4.9 5.17) (gear barrelAxis 24 10 phases.sun2) []
            , Kit.disc barrelAxis (z 4.72 4.9) 2.9

            -- Down through the barrels' floor and the bridge to the output wheel.
            , Kit.disc barrelAxis (z out.z.low 4.72) 0.78
            , Kit.Wheel.wheel { bore = 0 } out
            ]
        )
        -- It bears on the barrel arbor's lower pivot below the floor.
        (Kit.drill (z 3.9 5.17) [ ( barrelAxis, 0.62 ) ]
            ++ Kit.drill (z out.z.low 3.9) [ ( barrelAxis, 0.3 ) ]
        )


detentPivot : Point
detentPivot =
    let
        ( x, y ) =
            polar barrelAxis 2.45 (degrees -7.5)

        -- Along the tangent, so that the turn draws the nose straight out.
        t =
            degrees 82.5
    in
    ( x + 1.5 * cos t, y + 1.5 * sin t )


{-| The turn that lifts the detent out of the output wheel's teeth.
-}
detentLift : Float
detentLift =
    let
        away a =
            Follow.dist (Follow.spin detentPivot a detentNose) barrelAxis
    in
    if away 0.22 > away -0.22 then
        0.22

    else
        -0.22


detentNose : Point
detentNose =
    polar barrelAxis (1.92 - 0.05) (degrees -7.5)


detent : Solid
detent =
    Cut
        (Kit.union
            -- A finger comes in along the radius, clear of the other teeth.
            [ strip (z 3.22 3.38) [ ( detentPivot, 0.25 ), ( polar barrelAxis 2.45 (degrees -7.5), 0.12 ), ( detentNose, 0.05 ) ]
            , Kit.disc detentPivot (z 3.22 3.38) 0.35
            ]
        )
        (Kit.drill (z 3.22 3.38) [ ( detentPivot, 0.16 ) ])


planet : Float -> Float -> Span -> Solid
planet bearing phase level =
    prism level (gear (planetAt bearing) 10 24 phase) [ ( planetAt bearing, 0.2 ) ]


planetPin : Float -> Float -> Solid
planetPin bearing low =
    Kit.disc (planetAt bearing) (z low 6.02) 0.2


cover : Solid
cover =
    Kit.tube barrelAxis (z 5.65 5.76) 1.3 0.8


ballCircle : Float
ballCircle =
    3.2


ballRadius : Float
ballRadius =
    0.15


ball : Solid
ball =
    Kit.revolve ( 0, 0 )
        (List.map (\i -> ( ballRadius * sin (pi * toFloat i / 6), -ballRadius * cos (pi * toFloat i / 6) )) (List.range 0 6))


innerRace : Solid
innerRace =
    Kit.tube barrelAxis (z 4.72 5.02) (ballCircle - ballRadius) 2.9


outerRace : Solid
outerRace =
    Kit.tube barrelAxis (z 4.72 5.87) 3.6 (ballCircle + ballRadius)


retainer : Solid
retainer =
    Kit.tube barrelAxis (z 4.62 4.72) 3.6 3.3


ballBearings : List Float
ballBearings =
    List.map (\i -> 2 * pi * toFloat i / 7) (List.range 0 6)


{-| A ring over the balls whose holes space them.
-}
cage : Solid
cage =
    Cut (Kit.tube barrelAxis (z 4.99 5.05) (ballCircle + 0.14) (ballCircle - 0.14))
        (Kit.drill (z 4.99 5.05) (List.map (\a -> ( polar barrelAxis ballCircle a, 0.1 )) ballBearings))



-- Train


staffOf : Arbor -> Float -> Float -> Float -> List Solid -> Solid
staffOf a radius low high wheels =
    Kit.union
        (Kit.arbor (at a)
            [ { radius = 0.15, from = low, to = low + 0.45 }
            , { radius = radius, from = low + 0.45, to = high }
            , { radius = 0.15, from = high, to = high + 0.3 }
            ]
            :: wheels
        )


secondArbor : Solid
secondArbor =
    staffOf Layout.strike2
        0.3
        3.45
        7.65
        [ Kit.Wheel.wheel { bore = 0 } Layout.strike2Pinion
        , Kit.Wheel.spoked { bore = 0, spokes = 4, hub = 0.6, arm = 0.3, rim = 0.35 } Layout.strike2Wheel
        ]


thirdArbor : Solid
thirdArbor =
    staffOf Layout.strike3
        0.25
        3.45
        7.65
        [ Kit.Wheel.wheel { bore = 0 } Layout.strike3Pinion
        , Kit.Wheel.spoked { bore = 0, spokes = 4, hub = 0.6, arm = 0.3, rim = 0.4 } Layout.strike3Wheel
        ]


fourthArbor : Solid
fourthArbor =
    staffOf Layout.strike4
        0.25
        3.05
        7.65
        [ Kit.Wheel.wheel { bore = 0 } Layout.strike4Pinion
        , Kit.Wheel.spoked { bore = 0, spokes = 4, hub = 0.6, arm = 0.3, rim = 0.4 } Layout.strike4Wheel
        ]



-- Governor


governorAxis : Point
governorAxis =
    at Layout.governor


drumInner : Float
drumInner =
    3


{-| The fixed drum the weights brake against, with the bridge of the governor's
lower pivot and the pivot of the fourth wheel.
-}
governorDrum : Solid
governorDrum =
    let
        outer =
            Layout.governorDrum.radius
    in
    Cut
        (Kit.union
            [ Kit.tube governorAxis (z 3.2 4.1) outer drumInner
            , strip (z 3.2 3.4) [ ( Kit.add governorAxis ( -3.3, 0 ), 0.5 ), ( governorAxis, 0.6 ), ( Kit.add governorAxis ( 3.3, 0 ), 0.5 ) ]
            , Kit.disc (at Layout.strike4) (z 3.2 3.5) 0.55
            ]
        )
        (Kit.drill (z 3.2 4.1) [ ( governorAxis, 0.15 ), ( at Layout.strike4, 0.25 ) ])


governorStaff : Solid
governorStaff =
    staffOf Layout.governor 0.3 3.2 7.65 [ Kit.Wheel.wheel { bore = 0 } Layout.governorPinion ]


{-| A point of the governor at rest, from its axis.
-}
onGovernor : Float -> Float -> Float -> Point
onGovernor side x y =
    Kit.add governorAxis ( side * x, side * y )


{-| The S-shaped carrier with its two polished ends and the springs' studs.
-}
governorCarrier : Solid
governorCarrier =
    let
        arm side =
            [ strip (z 3.5 3.7) [ ( governorAxis, 0.35 ), ( onGovernor side 1.1 -0.5, 0.25 ), ( onGovernor side 2 0, 0.28 ) ]
            , Kit.disc (onGovernor side 2 0) (z 3.5 4.02) 0.12
            , strip (z 3.5 3.7) [ ( governorAxis, 0.3 ), ( onGovernor side -0.3 1.5, 0.22 ) ]
            , Kit.disc (onGovernor side -0.3 1.5) (z 3.5 4.08) 0.1
            ]
    in
    Cut (Kit.union (Kit.disc governorAxis (z 3.5 3.7) 0.55 :: arm 1 ++ arm -1))
        (Kit.drill (z 3.5 3.7) [ ( governorAxis, 0.3 ) ])


weightRest : Float -> Point
weightRest side =
    onGovernor side (2 + cos (degrees 110)) (sin (degrees 110))


weightPin : Float -> Point
weightPin side =
    onGovernor side (2 + 0.45 * cos (degrees 110)) (0.45 * sin (degrees 110))


weight : Float -> Solid
weight side =
    Cut
        (Kit.union
            [ strip (z 3.72 3.9) [ ( onGovernor side 2 0, 0.22 ), ( weightRest side, 0.22 ) ]
            , Kit.disc (weightRest side) (z 3.72 4) 0.55
            , Kit.disc (weightPin side) (z 3.72 4.08) 0.1
            ]
        )
        (Kit.drill (z 3.72 4.08) [ ( onGovernor side 2 0, 0.12 ) ])


{-| The straight spring from its stud to the weight's pin, which it draws in.
-}
weightSpring : Float -> Solid
weightSpring side =
    let
        stud =
            onGovernor side -0.3 1.5

        ( px, py ) =
            weightPin side

        ( sx, sy ) =
            stud

        l =
            sqrt ((px - sx) ^ 2 + (py - sy) ^ 2)

        -- Beside the pin, outward of it.
        off =
            ( -(py - sy) / l * side * 0.14 * side, (px - sx) / l * 0.14 )

        end =
            Kit.add ( px, py ) off
    in
    Cut
        (Kit.union
            [ strip (z 4.02 4.08) [ ( Kit.add stud off, 0.04 ), ( end, 0.04 ) ]
            , Kit.disc stud (z 4.02 4.08) 0.16
            ]
        )
        (Kit.drill (z 4.02 4.08) [ ( stud, 0.1 ) ])


{-| How far a weight has swung out: the governor runs up in the first quarter
second of a strike and down as it ends.
-}
spread : Moment -> Float
spread m =
    case m.sounding of
        Just s ->
            degrees -34 * clamp 0 1 (min ((s.elapsed - 0.5) / 0.25) ((s.duration - s.elapsed) / 0.2))

        Nothing ->
            0


pose : Moment -> List ( String, Pose )
pose m =
    let
        w =
            wheelTurns m.arbor

        turn c a =
            Pose.turn c a

        -- The date repeater's output, and the carrier midway between the two.
        date =
            -m.dateLifts * pi / 60

        barrel =
            (w.drum + date) / 2

        differential id =
            ( id, turn barrelAxis w.drum )

        -- Planet spins about their own pins, relative to the held sun.
        planetPose bearing spin =
            Pose.turn (planetAt bearing) (spin - barrel)
                |> Pose.andThen (Pose.turn barrelAxis barrel)

        bearings =
            case planetBearings of
                a :: b :: _ ->
                    [ ( "strike-planet-a", planetPose a (barrel - (w.drum - barrel) * 2.4) )
                    , ( "strike-planet-b", planetPose b (barrel - (date - barrel) * 2.4) )
                    ]

                _ ->
                    []

        balls =
            List.indexedMap
                (\i a ->
                    ( "strike-bearing-ball-" ++ String.fromInt (i + 1)
                    , Pose.move (Tuple.first (polar barrelAxis ballCircle (a + (barrel + date) / 2)) - Tuple.first (polar barrelAxis ballCircle a))
                        (Tuple.second (polar barrelAxis ballCircle (a + (barrel + date) / 2)) - Tuple.second (polar barrelAxis ballCircle a))
                        0
                    )
                )
                ballBearings

        out =
            spread m

        governed p =
            p |> Pose.andThen (Pose.turn governorAxis w.governor)

        weights =
            List.concatMap
                (\( name, side ) ->
                    let
                        pivot =
                            onGovernor side 2 0

                        stud =
                            onGovernor side -0.3 1.5

                        moved =
                            Kit.add pivot (Kit.rotate out (Tuple.mapBoth (\x -> x - Tuple.first pivot) (\y -> y - Tuple.second pivot) (weightPin side)))

                        angle ( ax, ay ) ( bx, by ) =
                            atan2 (by - ay) (bx - ax)
                    in
                    [ ( "strike-governor-weight-" ++ name, governed (Pose.turn pivot out) )
                    , ( "strike-governor-spring-" ++ name, governed (Pose.turn stud (angle stud moved - angle stud (weightPin side))) )
                    ]
                )
                [ ( "a", 1 ), ( "b", -1 ) ]
    in
    [ ( "strike-barrel", turn barrelAxis barrel )
    , ( "strike-carrier", turn barrelAxis barrel )
    , differential "strike-sun-1"
    , differential "strike-drum"
    , ( "strike-pin-a", turn barrelAxis barrel )
    , ( "strike-pin-b", turn barrelAxis barrel )
    , ( "strike-outer-race", turn barrelAxis barrel )
    , ( "strike-retainer", turn barrelAxis barrel )
    , ( "strike-sun-2", turn barrelAxis date )
    , ( "strike-inner-race", turn barrelAxis date )
    , ( "strike-cage", turn barrelAxis ((barrel + date) / 2) )
    , ( "strike-date-detent"
      , Pose.turn detentPivot
            (if m.dateLifts > 0 then
                detentLift

             else
                0
            )
      )
    , ( "strike-wheel-2", turn (at Layout.strike2) w.two )
    , ( "strike-wheel-3", turn (at Layout.strike3) w.three )
    , ( "strike-wheel-4", turn (at Layout.strike4) w.four )
    , ( "strike-governor", turn governorAxis w.governor )
    , ( "strike-governor-carrier", turn governorAxis w.governor )
    ]
        ++ bearings
        ++ balls
        ++ weights


arbored : Arbor -> Part -> Part
arbored a =
    Part.on a.id


barrelPart : String -> String -> Finish -> Part.Evidence -> Solid -> Part
barrelPart id name finish evidence solid =
    part id name finish evidence solid |> arbored Layout.strikeBarrel


of19 : String
of19 =
    "strikework differential: 7.2 mm, 19 parts, 7 balls of 0.3 mm officially; its wheels and stack are ours"


parts : List Part
parts =
    let
        balls =
            List.indexedMap
                (\i a ->
                    barrelPart ("strike-bearing-ball-" ++ String.fromInt (i + 1)) "Bearing ball" Steel (official of19) ball
                        |> Part.at (Pose.move (Tuple.first (polar barrelAxis ballCircle a)) (Tuple.second (polar barrelAxis ballCircle a)) 4.87)
                        |> Part.step "strike-balls"
                )
                ballBearings

        pinOf id name bearing low =
            barrelPart id name Steel (official of19) (planetPin bearing low)

        planets =
            case planetBearings of
                a :: b :: _ ->
                    [ barrelPart "strike-planet-a" "Differential planet A" Steel (official of19) (planet a phases.planetA (z 5.2 5.65))
                    , barrelPart "strike-planet-b" "Differential planet B" Steel (official of19) (planet b phases.planetB (z 4.95 5.45))
                    , pinOf "strike-pin-a" "Planet pin A" a 5.2
                    , pinOf "strike-pin-b" "Planet pin B" b 4.95
                    ]

                _ ->
                    []
    in
    [ barrelPart "strike-drum" "Strikework barrel drum" Gilt (inferred "Layout: 80 teeth") drum
    , barrelPart "strike-spring-upper" "Strikework mainspring, upper" Steel (inferred "") (mainspring 6.4)
    , barrelPart "strike-cover" "Differential cover washer" Steel (official of19) cover
    , barrelPart "strike-sun-1" "Differential sun to the sonnerie" Steel (official of19) sun1
    , barrelPart "strike-carrier" "Differential carrier" Brass (official of19) carrier
    ]
        ++ planets
        ++ [ barrelPart "strike-cage" "Bearing cage" Brass (official of19) cage ]
        ++ balls
        ++ [ barrelPart "strike-outer-race" "Bearing outer ring" Steel (official of19) outerRace
           , barrelPart "strike-retainer" "Bearing retaining ring" Steel (official of19) retainer
           , barrelPart "strike-inner-race" "Bearing inner ring" Steel (official of19) innerRace
           , barrelPart "strike-sun-2" "Differential sun and output wheel to the date repeater" Steel (official of19) heldSun
           , barrelPart "strike-date-detent" "Detent of the date repeater output" Steel (inferred "lifted by the date repeater's release") detent
           , part "strike-date-detent-post" "Detent post" Steel (inferred "") (post detentPivot (z 3.22 3.9) 0.16)
           , barrelPart "strike-barrel" "Strikework barrels, twin" Gilt (Part.evidence Part.Official "M63" "a double barrel; sizes are ours") barrelBox
           , barrelPart "strike-spring-lower" "Strikework mainspring, lower" Steel (inferred "") (mainspring 4.35)
           , barrelPart "strike-barrel-arbor" "Strikework barrel arbor" Steel (inferred "") barrelArbor
           , part "strike-wheel-2" "Strike second wheel and pinion" Brass (inferred "Layout: teeth and module") secondArbor |> arbored Layout.strike2
           , part "strike-wheel-3" "Strike third wheel and pinion" Brass (inferred "Layout: teeth and module") thirdArbor |> arbored Layout.strike3
           , part "strike-wheel-4" "Strike fourth wheel and pinion" Brass (inferred "Layout: teeth and module") fourthArbor |> arbored Layout.strike4
           , part "strike-governor" "Governor arbor and pinion" Steel (inferred "Layout: teeth and module") governorStaff |> arbored Layout.governor
           , part "strike-governor-carrier" "Governor carrier" Steel (Part.evidence Part.Photo "SJX" "S-shaped carrier with polished ends") governorCarrier |> arbored Layout.governor
           ]
        ++ List.concatMap
            (\( name, side ) ->
                [ part ("strike-governor-weight-" ++ name) "Governor weight" Gold (Part.evidence Part.Photo "SJX" "two gold weights") (weight side) |> arbored Layout.governor
                , part ("strike-governor-spring-" ++ name) "Governor spring" Steel (Part.evidence Part.Photo "SJX" "two straight wire springs") (weightSpring side) |> arbored Layout.governor
                ]
            )
            [ ( "a", 1 ), ( "b", -1 ) ]
        ++ [ part "strike-governor-drum" "Governor drum" Nickel (Part.evidence Part.Photo "P363" "a drum 3.7 mm in radius") governorDrum |> arbored Layout.governor ]
