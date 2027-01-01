module Base.Strike.Train exposing (items, meshes, pivotList, wheels)

{-| The strike barrel below the main plate: striking spring, ratchet and pawl on the shaft, and the train
to the silent centrifugal governor (CH719884A2; governor type inferred from its figure).
-}

import Base.Strike.Geometry exposing (..)
import Base.Strike.Kinematics as Kinematics
import Cad.Solid exposing (Solid(..))
import Finish
import Gear
import Model exposing (Evidence(..), Mesh, Pivot, Pose, State, Wheel)


teeth : { barrel : Int, pinion1 : Int, wheel1 : Int, pinion2 : Int, wheel2 : Int, pinion3 : Int }
teeth =
    Kinematics.wheelTeeth


{-| Placed clear of the third wheel of the going train (radius 6.4) and of the arbor of hammer 1. The jewels
seen at (-7.5, -3.4) and beyond lie inside that wheel in this model.
-}
first : Point
first =
    ( -9.95, -5.19 )


second : Point
second =
    ( -10.66, -7.4 )


governorAxis : Point
governorAxis =
    ( -10.11, -9.5 )


module1 : Float
module1 =
    2 * distance shaft first / toFloat (teeth.barrel + teeth.pinion1)


module2 : Float
module2 =
    2 * distance first second / toFloat (teeth.wheel1 + teeth.pinion2)


module3 : Float
module3 =
    2 * distance second governorAxis / toFloat (teeth.wheel2 + teeth.pinion3)


phase1 : Float
phase1 =
    Gear.meshPhase { at = shaft, teeth = teeth.barrel, phase = 0 } { at = first, teeth = teeth.pinion1 }


phase2 : Float
phase2 =
    Gear.meshPhase { at = first, teeth = teeth.wheel1, phase = 0 } { at = second, teeth = teeth.pinion2 }


phase3 : Float
phase3 =
    Gear.meshPhase { at = second, teeth = teeth.wheel2, phase = 0 } { at = governorAxis, teeth = teeth.pinion3 }


shaftSolid : Solid
shaftSolid =
    Gear.arbor shaft 3.25 [ ( 4.21, 0.35 ) ]


{-| A spiral strip from the shaft outwards.
-}
striking : Solid
striking =
    let
        strip offset =
            List.map
                (\i ->
                    let
                        t =
                            toFloat i / 180
                    in
                    polar shaft (0.37 + offset + 1.9 * t) (360 * 5 * t)
                )
                (List.range 0 180)
    in
    prism 3.35 4.1 (strip 0.08 ++ List.reverse (strip 0))


barrelWheel : Solid
barrelWheel =
    Gear.wheel { at = shaft, z = 4.22, height = 0.18, teeth = teeth.barrel, module_ = module1, phase = 0, bore = 0.36, arms = 5 }


ratchet : Solid
ratchet =
    Gear.ratchet { at = shaft, z = 4.5, height = 0.18, teeth = 24, tip = 1.5, root = 1.25, phase = degrees 4, bore = 0.35 }


pawlStud : Point
pawlStud =
    polar shaft 2.05 100


pawlPivot : Solid
pawlPivot =
    pin pawlStud 0.15 4.48 4.72


pawl : Solid
pawl =
    Gear.lever
        { path = [ ( pawlStud, 0.5 ), ( polar shaft 1.72 78, 0.3 ), ( polar shaft 1.4 66, 0.06 ) ]
        , bores = [ ( pawlStud, 0.15 ) ]
        , z = 4.5
        , height = 0.18
        }


{-| The wire spring that holds the pawl in, on a post of the wheel.
-}
pawlSpring : Solid
pawlSpring =
    Gear.union
        [ Gear.lever { path = [ ( polar shaft 2.3 55, 0.12 ), ( polar shaft 2.1 68, 0.08 ), ( polar shaft 1.95 80, 0.06 ) ], bores = [], z = 4.52, height = 0.12 }
        , pin (polar shaft 2.3 55) 0.14 4.48 4.66
        ]


arborAt : Point -> Float -> Float -> List Solid -> Solid
arborAt at z top items_ =
    Gear.union (pin at 0.2 z top :: items_)


arbor1 : Solid
arbor1 =
    arborAt first
        3.9
        4.95
        [ Gear.pinion { at = first, z = 4.2, height = 0.22, leaves = teeth.pinion1, module_ = module1, phase = phase1, bore = 0 }
        , Gear.wheel { at = first, z = 4.7, height = 0.18, teeth = teeth.wheel1, module_ = module2, phase = 0, bore = 0, arms = 4 }
        ]


arbor2 : Solid
arbor2 =
    arborAt second
        3.85
        4.9
        [ Gear.pinion { at = second, z = 4.68, height = 0.24, leaves = teeth.pinion2, module_ = module2, phase = phase2, bore = 0 }
        , Gear.wheel { at = second, z = 3.96, height = 0.18, teeth = teeth.wheel2, module_ = module3, phase = 0, bore = 0, arms = 4 }
        ]


{-| Pinion and two flyweights that open against the drum.
-}
rotor : Solid
rotor =
    let
        weight a =
            prism 4.45
                4.7
                (arc governorAxis 1.14 (a - 35) (a + 35) ++ List.reverse (arc governorAxis 0.8 (a - 35) (a + 35)))

        spoke a =
            prism 4.45 4.7 (box governorAxis 0.16 (polar governorAxis 0.9 a) 0.16)
    in
    arborAt governorAxis
        3.85
        4.9
        [ Gear.pinion { at = governorAxis, z = 3.94, height = 0.22, leaves = teeth.pinion3, module_ = module3, phase = phase3 + 0.06, bore = 0 }
        , weight 0
        , weight 180
        , spoke 0
        , spoke 180
        ]


drum : Solid
drum =
    tube governorAxis 1.2 1.38 4.4 4.8



-- Motion: nothing turns while the slide winds; the spring drives the train as the shaft comes back.


unwound : State -> Float
unwound state =
    degrees (Kinematics.motion state.strike).unwound


spun : Point -> Float -> State -> Pose
spun at ratio state =
    Model.turn at (ratio * unwound state)


ratio1 : Float
ratio1 =
    -(toFloat teeth.barrel / toFloat teeth.pinion1)


ratio2 : Float
ratio2 =
    -ratio1 * toFloat teeth.wheel1 / toFloat teeth.pinion2


ratio3 : Float
ratio3 =
    -ratio2 * toFloat teeth.wheel2 / toFloat teeth.pinion3


items : List Item
items =
    let
        part =
            item 3

        shaftTurn s =
            Model.turn shaft -(degrees (Kinematics.motion s.strike).shaft)
    in
    [ moving shaftTurn (part Finish.steel Patent "CH719884A2 (16)" "shaft" "Repeater shaft" shaftSolid)
    , fixed (part Finish.blued Patent "CH719884A2, drawn wound as at rest" "mainspring" "Striking spring" striking)
    , moving shaftTurn (part Finish.steel Patent "CH719884A2 (201)" "ratchet" "Ratchet" ratchet)
    , moving (spun shaft 1) (part Finish.brushedGold Patent "CH719884A2 (205); 84 teeth inferred" "barrel_wheel" "Strike wheel, 84" barrelWheel)
    , moving (spun shaft 1) (part Finish.steel Patent "CH719884A2" "pawl_stud" "Pawl stud" pawlPivot)
    , moving (spun shaft 1) (part Finish.steel Patent "CH719884A2" "pawl" "Pawl" pawl)
    , moving (spun shaft 1) (part Finish.steel Patent "CH719884A2 (203)" "pawl_spring" "Pawl spring" pawlSpring)
    , moving (spun first ratio1) (part Finish.brushedGold Inferred "train of MOVEMENT.md" "wheel_1" "Strike train, first wheel" arbor1)
    , moving (spun second ratio2) (part Finish.brushedGold Inferred "train of MOVEMENT.md" "wheel_2" "Strike train, second wheel" arbor2)
    , moving (spun governorAxis ratio3) (part Finish.steel Patent "CH719884A2 (22); flyweights inferred" "governor" "Governor rotor" rotor)
    , fixed (part Finish.brushed Inferred "the flyweights brake against it" "governor_drum" "Governor drum" drum)
    ]


wheels : List Wheel
wheels =
    let
        wheel id arbor ( x, y ) n m z h =
            Wheel ("strike_" ++ id) ("strike_" ++ arbor) x y n m z h
    in
    [ wheel "barrel_wheel" "barrel" shaft teeth.barrel module1 4.22 0.18
    , wheel "pinion_1" "first" first teeth.pinion1 module1 4.2 0.22
    , wheel "wheel_1" "first" first teeth.wheel1 module2 4.7 0.18
    , wheel "pinion_2" "second" second teeth.pinion2 module2 4.68 0.24
    , wheel "wheel_2" "second" second teeth.wheel2 module3 3.96 0.18
    , wheel "pinion_3" "governor" governorAxis teeth.pinion3 module3 3.94 0.22
    ]


meshes : List Mesh
meshes =
    [ ( "strike_barrel_wheel", "strike_pinion_1" )
    , ( "strike_wheel_1", "strike_pinion_2" )
    , ( "strike_wheel_2", "strike_pinion_3" )
    ]


pivotList : List Pivot
pivotList =
    pivots "first" first 0.2 True 3.9 4.95
        ++ pivots "second" second 0.2 True 3.85 4.9
        ++ pivots "governor" governorAxis 0.2 True 3.85 4.9
