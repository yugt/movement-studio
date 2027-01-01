module Base.Going.Train exposing (barrelAt, barrelPhase, barrelTeeth, cageAngle, cageModule, drumAngle, intermediateAt, meshes, parts, pivots, pose, thirdAt, wheels)

import Base.Going.Kit as Kit exposing (part, tau)
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Layout
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)


{-| Mean motion of the tourbillon cage, radians after `running` seconds: one turn a minute, clockwise seen from the
back (so negative here). The escapement adds the steps.
-}
cageAngle : Float -> Float
cageAngle running =
    -tau * running / 60


centreAngle : Float -> Float
centreAngle running =
    cageAngle running / 60


thirdAngle : Float -> Float
thirdAngle running =
    -(centreAngle running) * 90 / 12


intermediateAngle : Float -> Float
intermediateAngle running =
    -(centreAngle running) * 32 / 48


drumAngle : Float -> Float
drumAngle running =
    -(intermediateAngle running) * 12 / 96


barrelModule : Float
barrelModule =
    0.13


intermediateModule : Float
intermediateModule =
    0.17


centreModule : Float
centreModule =
    0.134


cageModule : Float
cageModule =
    0.13


barrelTeeth : Int
barrelTeeth =
    96


barrelAt : Point
barrelAt =
    Layout.barrelAxis


barrelPhase : Float
barrelPhase =
    0


intermediateAt : Point
intermediateAt =
    Kit.between barrelAt (Gear.centreDistance barrelModule 96 12) ( 0, 0 ) (Gear.centreDistance intermediateModule 48 32) 1


{-| On the far side of the centre from the intermediate arbor, which its 96 teeth would otherwise cover.
-}
thirdAt : Point
thirdAt =
    Kit.between ( 0, 0 ) (Gear.centreDistance centreModule 90 12) Layout.tourbillonAxis (Gear.centreDistance cageModule 96 12) -1


{-| The cage pinion is taken to have a leaf pointing at the centre when the cage is at rest.
-}
thirdPhase : Float
thirdPhase =
    Gear.meshPhase { at = Layout.tourbillonAxis, teeth = 12, phase = pi / 2 } { at = thirdAt, teeth = 96 }


thirdPinionPhase : Float
thirdPinionPhase =
    0


centrePhase : Float
centrePhase =
    Gear.meshPhase { at = thirdAt, teeth = 12, phase = thirdPinionPhase } { at = ( 0, 0 ), teeth = 90 }


centrePinionPhase : Float
centrePinionPhase =
    0


intermediatePhase : Float
intermediatePhase =
    Gear.meshPhase { at = ( 0, 0 ), teeth = 32, phase = centrePinionPhase } { at = intermediateAt, teeth = 48 }


intermediatePinionPhase : Float
intermediatePinionPhase =
    Gear.meshPhase { at = barrelAt, teeth = 96, phase = barrelPhase } { at = intermediateAt, teeth = 12 }



-- z layers, see GoingTest


centreZ : ( Float, Float )
centreZ =
    ( 4.12, 4.36 )


thirdZ : ( Float, Float )
thirdZ =
    ( 4.42, 4.66 )


upperZ : ( Float, Float )
upperZ =
    ( 4.72, 4.94 )


barrelZ : ( Float, Float )
barrelZ =
    ( 5.05, 5.5 )


gear : Point -> ( Float, Float ) -> Int -> Float -> Float -> Solid
gear at ( from, to ) teeth module_ phase =
    Kit.spoked at from to teeth module_ phase 0


leaves : Point -> ( Float, Float ) -> Int -> Float -> Float -> Solid
leaves at ( from, to ) n module_ phase =
    Gear.pinion { at = at, z = from, height = to - from, leaves = n, module_ = module_, phase = phase, bore = 0 }


parts : List Part
parts =
    [ part "intermediate"
        "Intermediate wheel and pinion"
        4
        Finish.brushedGold
        (Gear.union
            [ Gear.arbor intermediateAt 3.5 [ ( 0.25, 0.15 ), ( 1.75, 0.3 ), ( 0.18, 0.15 ) ]
            , gear intermediateAt upperZ 48 intermediateModule intermediatePhase
            , leaves intermediateAt barrelZ 12 barrelModule intermediatePinionPhase
            ]
        )
    , part "third"
        "Third wheel and pinion"
        4
        Finish.brushedGold
        (Gear.union
            [ Gear.arbor thirdAt 3.5 [ ( 0.25, 0.15 ), ( 1.15, 0.3 ), ( 0.1, 0.15 ) ]
            , leaves thirdAt centreZ 12 centreModule thirdPinionPhase
            , gear thirdAt thirdZ 96 cageModule thirdPhase
            ]
        )
    , part "centre_wheel"
        "Centre wheel and pinion, friction pipe"
        4
        Finish.brushedGold
        (Cut
            (Gear.union
                [ Kit.disc ( 0, 0 ) 4.1 4.96 0.42
                , gear ( 0, 0 ) centreZ 90 centreModule centrePhase
                , leaves ( 0, 0 ) upperZ 32 intermediateModule centrePinionPhase
                ]
            )
            [ Kit.disc ( 0, 0 ) 4 5.1 0.35 ]
        )
    ]


wheel : String -> String -> Point -> Int -> Float -> ( Float, Float ) -> Wheel
wheel id arbor ( x, y ) teeth module_ ( from, to ) =
    { id = id, arbor = arbor, x = x, y = y, teeth = teeth, module_ = module_, z = from, height = to - from }


wheels : List Wheel
wheels =
    [ wheel "barrel_teeth" "barrel_drum" barrelAt barrelTeeth barrelModule barrelZ
    , wheel "intermediate_pinion" "intermediate" intermediateAt 12 barrelModule barrelZ
    , wheel "intermediate_wheel" "intermediate" intermediateAt 48 intermediateModule upperZ
    , wheel "centre_pinion" "centre_wheel" ( 0, 0 ) 32 intermediateModule upperZ
    , wheel "centre_teeth" "centre_wheel" ( 0, 0 ) 90 centreModule centreZ
    , wheel "third_pinion" "third" thirdAt 12 centreModule centreZ
    , wheel "third_teeth" "third" thirdAt 96 cageModule thirdZ
    ]


meshes : List Mesh
meshes =
    [ ( "barrel_teeth", "intermediate_pinion" )
    , ( "intermediate_wheel", "centre_pinion" )
    , ( "centre_teeth", "third_pinion" )
    ]


pivot : String -> Point -> Float -> Int -> Float -> Pivot
pivot id ( x, y ) z side radius =
    { id = id, x = x, y = y, z = z, side = side, radius = radius, jewel = True }


pivots : List Pivot
pivots =
    [ pivot "intermediate_back" intermediateAt 3.75 -1 0.15
    , pivot "intermediate_front" intermediateAt 5.68 1 0.15
    , pivot "third_back" thirdAt 3.75 -1 0.15
    , pivot "third_front" thirdAt 5 1 0.15
    ]


pose : State -> List ( String, Pose )
pose s =
    [ ( "intermediate", Model.turn intermediateAt (intermediateAngle s.running) )
    , ( "third", Model.turn thirdAt (thirdAngle s.running) )
    , ( "centre_wheel", Model.turn ( 0, 0 ) (centreAngle s.running) )
    ]
