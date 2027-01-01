module Base.Going.Barrel exposing (Pack, arborAngle, parts, pivots, pose, ratchetPhase, runSeconds, spring, springPack, turns, wheels)

{-| Going barrel, mainspring, barrel arbor, ratchet wheel, click and click spring.
-}

import Base.Going.Kit as Kit exposing (part, polar, tau)
import Base.Going.Train as Train
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Model exposing (Part, Pivot, Pose, State, Wheel)
import Watch.Mainspring as Spring


at : Point
at =
    Train.barrelAt


{-| Turns wound into the spring between empty and full: 72 h at 12 h a turn of the drum.
-}
turns : Float
turns =
    6


runSeconds : Float
runSeconds =
    turns * 12 * 3600


{-| The click holds the arbor between winds. Subtract the run time already
charged to reserve, not the drum's instantaneous recoil and release.
-}
arborAngle : State -> Float
arborAngle s =
    tau * turns * (1 - s.reserve - s.running / runSeconds)


spring : Spring.Spec {}
spring =
    { youngsModulusGPa = 200
    , heightMm = 1.9
    , thicknessMm = 0.11
    , lengthMm = 306
    , barrelInnerDiameterMm = 10.8
    , arborDiameterMm = 3.4
    , trainEfficiency = 0.7
    , escapementEfficiency = 0.35
    }


{-| The shape `shared/renderer/mainspring.js` (transferRibbon) deforms; radii from the arbor.
-}
type alias Pack =
    { turns : Float, inner : Float, pitch : Float, gap : Float, transfer : Float, span : Float, phase : Float }


{-| Coils on the arbor, a crossing, coils on the drum wall; the crossing moves so that the length stays.
-}
springPack : Float -> Pack
springPack reserve =
    let
        inner =
            Spring.arborRadiusMm spring + spring.thicknessMm / 2 + 0.015

        outer =
            Spring.barrelInnerRadiusMm spring - spring.thicknessMm / 2 - 0.03

        pitch =
            spring.thicknessMm + 0.012

        count =
            10.9 + turns * clamp 0 1 reserve

        gap =
            outer - inner - count * pitch
    in
    { turns = count
    , inner = inner
    , pitch = pitch
    , gap = gap
    , transfer = (outer * count - pitch * count * count / 2 - spring.lengthMm / tau) / gap
    , span = 1.65
    , phase = 0
    }


radiusAt : Pack -> Float -> Float
radiusAt p n =
    let
        t =
            clamp 0 1 ((n - p.transfer) / p.span + 0.5)
    in
    p.inner + n * p.pitch + p.gap * t * t * (3 - 2 * t)


ribbon : Solid
ribbon =
    let
        p =
            springPack 1

        count =
            ceiling (p.turns * 24)

        flank side i =
            let
                n =
                    p.turns * toFloat i / toFloat count
            in
            polar at (radiusAt p n + side * spring.thicknessMm / 2) (p.phase + tau * n)

        stations =
            List.range 0 count
    in
    Ribbon { outer = List.map (flank 1) stations, inner = List.map (flank -1) stations, zMin = 5.33, height = spring.heightMm }


drum : Solid
drum =
    let
        wall =
            Spring.barrelInnerRadiusMm spring

        outerEnd =
            tau * (springPack 1).turns
    in
    Gear.union
        [ Cut
            (Gear.union
                [ Gear.wheel { at = at, z = 5.05, height = 0.45, teeth = Train.barrelTeeth, module_ = 0.13, phase = Train.barrelPhase, bore = 0, arms = 0 }
                , Kit.disc at 5.05 7.45 5.7
                ]
            )
            [ Kit.disc at 5.3 7.3 wall
            , Kit.disc at 7.3 7.6 5.55
            , Kit.disc at 5 7.6 0.9
            ]

        -- hook of the outer end
        , Kit.disc (polar at (wall - 0.01) (outerEnd + 0.12)) 5.29 6.6 0.04
        ]


cover : Solid
cover =
    Gear.disc { at = at, z = 7.3, height = 0.15, radius = 5.55, bore = 0.9 }


arbor : Solid
arbor =
    Gear.union
        [ Gear.arbor at
            1.3
            [ ( 0.68, 0.35 )
            , ( 0.32, 0.7 )
            , ( 2.75, 0.55 )
            , ( 0.27, 0.9 )
            , ( 1.96, Spring.arborRadiusMm spring )
            , ( 0.17, 0.9 )
            , ( 0.55, 0.4 )
            ]
        , Kit.disc (polar at (Spring.arborRadiusMm spring - 0.02) 0) 5.9 6.7 0.03
        ]


ratchetZ : ( Float, Float )
ratchetZ =
    ( 1.98, 2.3 )


clickContact : Float
clickContact =
    degrees 120


ratchetPhase : Float
ratchetPhase =
    clickContact - pi / 84


ratchet : Solid
ratchet =
    Gear.union
        [ Kit.spoked at 1.98 2.3 84 Kit.ratchetModule ratchetPhase 0.7
        , Gear.disc { at = at, z = 1.98, height = 0.32, radius = 1, bore = 0.7 }
        ]


clickPivot : Point
clickPivot =
    ( 8.6, 3.85 )


clickTail : Point
clickTail =
    polar at 3.72 clickContact


click : Solid
click =
    let
        corner r across =
            let
                ( x, y ) =
                    polar at r clickContact

                ( u, v ) =
                    ( -(sin clickContact), cos clickContact )
            in
            ( x + across * u, y + across * v )
    in
    Cut
        (Gear.union
            [ Gear.lever
                { path = [ ( clickPivot, 0.55 ), ( clickTail, 0.34 ) ], bores = [], z = 1.98, height = 0.32 }
            , Gear.plate
                { outline = [ corner 3.31 -0.015, corner 3.47 -0.025, corner 3.72 -0.1, corner 3.72 0.1, corner 3.47 0.025, corner 3.31 0.015 ]
                , holes = []
                , bores = []
                , z = 1.98
                , height = 0.32
                }
            ]
        )
        [ Kit.disc clickPivot 1.9 2.4 0.16 ]


clickScrew : Solid
clickScrew =
    Gear.screw { at = clickPivot, z = 2.3, side = 1, head = 0.3, shank = 0.16, length = 0.55, slot = 0.6 }


springScrewAt : Point
springScrewAt =
    ( 11.7, 4.12 )


clickPress : Point
clickPress =
    ( 9.28, 3.76 )


clickSpring : Solid
clickSpring =
    Cut
        (Gear.union
            [ Gear.lever
                { path = [ ( springScrewAt, 0.5 ), ( ( 10.6, 4.3 ), 0.16 ), ( ( 9.8, 4.12 ), 0.14 ), ( clickPress, 0.14 ) ]
                , bores = []
                , z = 2.02
                , height = 0.24
                }
            , Kit.disc springScrewAt 2.02 2.3 0.3
            ]
        )
        [ Kit.disc springScrewAt 1.9 2.4 0.16 ]


springScrew : Solid
springScrew =
    Gear.screw { at = springScrewAt, z = 2.3, side = 1, head = 0.3, shank = 0.16, length = 0.55, slot = 2.1 }


parts : List Part
parts =
    [ part "barrel_drum" "Going barrel drum, 96 teeth" 6 Finish.brushedGold drum
    , part "mainspring" "Going mainspring" 6 Finish.steel ribbon
    , part "barrel_cover" "Going barrel cover" 7 Finish.brushedGold cover
    , part "barrel_arbor" "Going barrel arbor" 6 Finish.steel arbor
    , Kit.photo (part "ratchet_wheel" "Ratchet wheel, 84 teeth" 2 Finish.brushedGold ratchet)
    , part "click" "Click" 2 Finish.steel click
    , part "click_screw" "Click screw" 2 Finish.steel clickScrew
    , part "click_spring" "Click spring" 2 Finish.steel clickSpring
    , part "click_spring_screw" "Click spring screw" 2 Finish.steel springScrew
    ]


{-| How far the click stands out of the tooth space: out while a tooth passes under it, back in the next space.
-}
clickLift : State -> Float
clickLift s =
    let
        passed =
            -(arborAngle s) * 84 / tau

        part_ =
            passed - toFloat (floor passed)
    in
    0.19 * min 1 (min part_ (1 - part_) / 0.04)


swing : Point -> Point -> Point -> Float -> Float
swing ( px, py ) ( x, y ) ( ux, uy ) distance =
    distance * ((x - px) * uy - (y - py) * ux) / ((x - px) ^ 2 + (y - py) ^ 2)


clickAngle : State -> Float
clickAngle s =
    swing clickPivot clickTail ( cos clickContact, sin clickContact ) (clickLift s)


springAngle : State -> Float
springAngle s =
    let
        ( px, py ) =
            clickPivot

        ( x, y ) =
            clickPress

        a =
            clickAngle s

        moved =
            ( -a * (y - py), a * (x - px) )

        ( sx, sy ) =
            springScrewAt

        length =
            sqrt ((x - sx) ^ 2 + (y - sy) ^ 2)

        across =
            ( -(y - sy) / length, (x - sx) / length )
    in
    (Tuple.first moved * Tuple.first across + Tuple.second moved * Tuple.second across) / length


pose : State -> List ( String, Pose )
pose s =
    let
        wound =
            Model.turn at (arborAngle s)

        running =
            Model.turn at (Train.drumAngle s.running)
    in
    [ ( "barrel_drum", running )
    , ( "barrel_cover", running )
    , ( "mainspring", wound )
    , ( "barrel_arbor", wound )
    , ( "ratchet_wheel", wound )
    , ( "click", Model.turn clickPivot (clickAngle s) )
    , ( "click_spring", Model.turn springScrewAt (springAngle s) )
    ]


wheels : List Wheel
wheels =
    [ { id = "ratchet", arbor = "ratchet_wheel", x = Tuple.first at, y = Tuple.second at, teeth = 84, module_ = Kit.ratchetModule, z = Tuple.first ratchetZ, height = 0.32 } ]


pivot : String -> Point -> Float -> Int -> Float -> Pivot
pivot id ( x, y ) z side radius =
    { id = id, x = x, y = y, z = z, side = side, radius = radius, jewel = False }


pivots : List Pivot
pivots =
    [ pivot "barrel_back" at 1.75 -1 0.35
    , pivot "barrel_front" at 7.55 1 0.4
    , pivot "click_screw" clickPivot 1.75 -1 0.16
    , pivot "click_spring_screw" springScrewAt 1.75 -1 0.16
    ]
