module Base.Going.Keyless exposing (meshes, parts, pivots, pose, roll, rolling, stemPull, wheels, windingRoll)

{-| Stem, winding and sliding pinions, yoke, setting lever, detent spring, the winding wheels down to the ratchet,
the setting wheels up to the centre staff, and the lever that locks the crown while the watch strikes.
-}

import Base.Going.Barrel as Barrel
import Base.Going.Kit as Kit exposing (part, polar, tau)
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Layout
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)
import Show


{-| Travel of the stem when the crown is pulled, the same as the crown of the case.
-}
stemPull : Float
stemPull =
    0.8


slidingTravel : Float
slidingTravel =
    -0.75



-- Along the stem


stem : Solid
stem =
    let
        step ( from, to ) r =
            [ ( r, from ), ( r, to ) ]
    in
    TurnedX
        { z = Layout.stemZ
        , profile =
            ( 0, 13.99 )
                :: step ( 13.99, 16.85 ) 0.3
                ++ step ( 16.85, 16.95 ) 0.5
                ++ step ( 16.95, 17.35 ) 0.35
                ++ step ( 17.35, 17.45 ) 0.5
                ++ step ( 17.45, 17.7 ) 0.3
                ++ step ( 17.7, 18.12 ) 0.5
                ++ [ ( 0, 18.12 ) ]
        }


{-| Teeth on the end face of a pinion, `phase` measured from straight down about the stem.
-}
faceTeeth : { from : Float, to : Float, inner : Float, outer : Float, phase : Float } -> List Solid
faceTeeth f =
    let
        tooth i =
            let
                a =
                    f.phase + tau * toFloat i / 12

                corner r w =
                    ( r * cos a - w * sin a, r * sin a + w * cos a )
            in
            Kit.alongX
                (Prism
                    { outline = [ corner f.inner -0.04, corner f.outer -0.04, corner f.outer 0.04, corner f.inner 0.04 ]
                    , holes = []
                    , zMin = f.from
                    , height = f.to - f.from
                    }
                )
    in
    List.map tooth (List.range 0 11)


slidingPinion : Solid
slidingPinion =
    Gear.union
        (TurnedX
            { z = Layout.stemZ
            , profile = [ ( 0.305, 15 ), ( 0.5, 15 ), ( 0.5, 15.45 ), ( 0.35, 15.45 ), ( 0.35, 15.75 ), ( 0.5, 15.75 ), ( 0.5, 16.15 ), ( 0.305, 16.15 ) ]
            }
            :: faceTeeth { from = 14.8, to = 15.02, inner = 0.38, outer = 0.72, phase = 0 }
            ++ faceTeeth { from = 16.13, to = 16.25, inner = 0.36, outer = 0.48, phase = 0 }
        )


windingPinion : Solid
windingPinion =
    Gear.union
        (Kit.alongX (Gear.pinion { at = ( 0, 0 ), z = 16.25, height = 0.6, leaves = 12, module_ = 0.111, phase = pi / 12, bore = 0.305 })
            :: faceTeeth { from = 16.15, to = 16.27, inner = 0.36, outer = 0.48, phase = pi / 12 }
        )



-- Winding wheels, under the stem


crownAt : Point
crownAt =
    ( 15.45, 0 )


lowerTransferAt : Point
lowerTransferAt =
    ( crownAt |> Tuple.first |> (\x -> x - sqrt (3.3 ^ 2 - 2 ^ 2)), -2 )


idlerAt : Point
idlerAt =
    ( 7.1, -0.8 )


upperTransferAt : Point
upperTransferAt =
    Kit.between lowerTransferAt 3.1 idlerAt 2.8 1


windingModule : Float
windingModule =
    0.1


idlerPhase : Float
idlerPhase =
    Gear.meshPhase { at = ( 11.3, 0 ), teeth = 84, phase = Barrel.ratchetPhase } { at = idlerAt, teeth = 22 }


upperPhase : Float
upperPhase =
    Gear.meshPhase { at = idlerAt, teeth = 24, phase = 0 } { at = upperTransferAt, teeth = 32 }


lowerPhase : Float
lowerPhase =
    Gear.meshPhase { at = upperTransferAt, teeth = 32, phase = upperPhase } { at = lowerTransferAt, teeth = 30 }


crownPhase : Float
crownPhase =
    Gear.meshPhase { at = lowerTransferAt, teeth = 30, phase = lowerPhase } { at = crownAt, teeth = 36 }


windingWheel : Point -> Int -> Float -> Solid
windingWheel at teeth phase =
    Gear.wheel { at = at, z = 2.75, height = 0.3, teeth = teeth, module_ = windingModule, phase = phase, bore = 0, arms = 0 }


idler : Solid
idler =
    Gear.union
        [ Gear.arbor idlerAt 1.75 [ ( 0.23, 0.2 ), ( 1.22, 0.35 ) ]
        , Gear.pinion { at = idlerAt, z = 1.98, height = 0.32, leaves = 22, module_ = Kit.ratchetModule, phase = idlerPhase, bore = 0 }
        , windingWheel idlerAt 24 0
        ]


transfer : Point -> Int -> Float -> Solid
transfer at teeth phase =
    Gear.union [ windingWheel at teeth phase, Kit.stud at 2.75 3.2 0.35 ]


crownWheel : Solid
crownWheel =
    let
        tooth i =
            let
                a =
                    tau * toFloat i / 18

                corner r w =
                    ( Tuple.first crownAt + r * cos a - w * sin a, Tuple.second crownAt + r * sin a + w * cos a )
            in
            Prism
                { outline = [ corner 0.88 -0.06, corner 1.12 -0.06, corner 1.12 0.06, corner 0.88 0.06 ]
                , holes = []
                , zMin = 3.03
                , height = 0.59
                }
    in
    Gear.union
        (windingWheel crownAt 36 crownPhase
            :: Kit.stud crownAt 2.75 3.2 0.35
            :: List.map tooth (List.range 0 17)
        )



-- Setting wheels, under the train


settingModule : Float
settingModule =
    0.11


cornerAt : Point
cornerAt =
    ( 13.1, 0 )


setting1 : Point
setting1 =
    polar cornerAt (Gear.centreDistance settingModule 14 32) (degrees 105)


setting2 : Point
setting2 =
    ( Tuple.first setting1 - sqrt (3.52 ^ 2 - (2.75 - Tuple.second setting1) ^ 2), 2.75 )


setting3 : Point
setting3 =
    ( Tuple.first setting2 - 3.52, 2.75 )


setting4 : Point
setting4 =
    Kit.between setting3 3.52 ( 0, 0 ) 3.52 -1


settingZ : Float
settingZ =
    3.8


setting4Phase : Float
setting4Phase =
    Gear.meshPhase { at = ( 0, 0 ), teeth = 32, phase = 0 } { at = setting4, teeth = 32 }


setting3Phase : Float
setting3Phase =
    Gear.meshPhase { at = setting4, teeth = 32, phase = setting4Phase } { at = setting3, teeth = 32 }


setting2Phase : Float
setting2Phase =
    Gear.meshPhase { at = setting3, teeth = 32, phase = setting3Phase } { at = setting2, teeth = 32 }


setting1Phase : Float
setting1Phase =
    Gear.meshPhase { at = setting2, teeth = 32, phase = setting2Phase } { at = setting1, teeth = 32 }


cornerPhase : Float
cornerPhase =
    Gear.meshPhase { at = setting1, teeth = 32, phase = setting1Phase } { at = cornerAt, teeth = 14 }


settingWheel : Point -> Float -> Solid
settingWheel at phase =
    Gear.union
        [ Gear.wheel { at = at, z = settingZ, height = 0.27, teeth = 32, module_ = settingModule, phase = phase, bore = 0, arms = 0 }
        , Kit.stud at 3.75 4.07 0.3
        ]


cornerWheel : Solid
cornerWheel =
    Gear.union
        [ Gear.arbor cornerAt 3.2 [ ( 0.62, 0.45 ) ]
        , Gear.wheel { at = cornerAt, z = 3.3, height = 0.27, teeth = 18, module_ = settingModule, phase = pi / 18, bore = 0, arms = 0 }
        , Gear.pinion { at = cornerAt, z = settingZ, height = 0.27, leaves = 14, module_ = settingModule, phase = cornerPhase, bore = 0 }
        ]


{-| The centre staff drives the module; the train's wheels turn on it with friction, so that setting slips there.
-}
staff : Solid
staff =
    Gear.union
        [ Gear.arbor ( 0, 0 ) 3.5 [ ( 0.25, 0.2 ), ( 4.35, 0.35 ) ]
        , Gear.wheel { at = ( 0, 0 ), z = settingZ, height = 0.27, teeth = 32, module_ = settingModule, phase = 0, bore = 0, arms = 0 }
        , Gear.plate
            { outline = [ ( -0.3, -0.3 ), ( 0.3, -0.3 ), ( 0.3, 0.3 ), ( -0.3, 0.3 ) ]
            , holes = []
            , bores = []
            , z = 8.08
            , height = 0.08
            }
        ]



-- Levers, over the stem


leverZ : Float
leverZ =
    4.74


yokeAt : Point
yokeAt =
    ( 15.3, 3 )


settingLeverAt : Point
settingLeverAt =
    ( 17.15, 2.6 )


lockAt : Point
lockAt =
    ( 16.3, -1.15 )


{-| A stud through a lever, standing on the train bridge.
-}
post : Point -> Float -> Solid
post at top =
    Kit.stud at 3.75 top 0.22


flat : Float -> Float -> List ( Point, Float ) -> Point -> List Solid -> Solid
flat z height path at extra =
    Cut (Gear.union (Gear.lever { path = path, bores = [], z = z, height = height } :: extra))
        [ Kit.disc at (z - 0.5) (z + height + 0.5) 0.22 ]


yoke : Solid
yoke =
    flat leverZ
        0.21
        [ ( yokeAt, 0.7 ), ( ( 15.62, 1.4 ), 0.3 ), ( ( 15.6, 0 ), 0.28 ) ]
        yokeAt
        [ Kit.disc ( 15.6, 0 ) 4.55 4.95 0.12
        , Gear.lever { path = [ ( yokeAt, 0.4 ), ( ( 16.1, 2.83 ), 0.24 ) ], bores = [], z = leverZ, height = 0.21 }
        ]


settingLever : Solid
settingLever =
    flat leverZ
        0.21
        [ ( ( 17.15, 0 ), 0.3 ), ( ( 17.25, 1.4 ), 0.36 ), ( settingLeverAt, 0.7 ), ( ( 17.15, 3.5 ), 0.3 ) ]
        settingLeverAt
        [ Kit.disc ( 17.15, 0 ) 4.55 4.95 0.12
        , Gear.lever { path = [ ( settingLeverAt, 0.4 ), ( ( 16.38, 2.74 ), 0.22 ) ], bores = [], z = leverZ, height = 0.21 }
        ]


detentStudAt : Point
detentStudAt =
    ( 15.5, 4.1 )


detentSpring : Solid
detentSpring =
    flat leverZ
        0.21
        [ ( detentStudAt, 0.55 ), ( ( 16.3, 4.15 ), 0.18 ), ( ( 16.85, 3.9 ), 0.18 ), ( ( 17.1, 3.76 ), 0.2 ) ]
        detentStudAt
        []


lockLever : Solid
lockLever =
    flat 4.08
        0.24
        [ ( lockAt, 0.5 ), ( ( 17.585, -1.272 ), 0.16 ), ( ( 17.718, -0.749 ), 0.16 ) ]
        lockAt
        []


parts : List Part
parts =
    [ part "stem" "Winding stem" 4 Finish.steel stem
    , part "sliding_pinion" "Sliding pinion" 4 Finish.steel slidingPinion
    , part "winding_pinion" "Winding pinion" 4 Finish.steel windingPinion
    , part "crown_wheel" "Crown wheel" 3 Finish.steel crownWheel
    , part "winding_transfer_1" "Winding wheel, first" 3 Finish.steel (transfer lowerTransferAt 30 lowerPhase)
    , part "winding_transfer_2" "Winding wheel, second" 3 Finish.steel (transfer upperTransferAt 32 upperPhase)
    , Kit.photo (part "crown_idler" "Crown idler, pinion of 22" 2 Finish.steel idler)
    , part "setting_corner" "Setting wheel at the stem" 4 Finish.steel cornerWheel
    , part "setting_wheel_1" "Setting wheel, first" 4 Finish.steel (settingWheel setting1 setting1Phase)
    , part "setting_wheel_2" "Setting wheel, second" 4 Finish.steel (settingWheel setting2 setting2Phase)
    , part "setting_wheel_3" "Setting wheel, third" 4 Finish.steel (settingWheel setting3 setting3Phase)
    , part "setting_wheel_4" "Setting wheel, fourth" 4 Finish.steel (settingWheel setting4 setting4Phase)
    , part "centre_staff" "Centre staff and module coupling" 5 Finish.steel staff
    , part "yoke" "Yoke" 5 Finish.steel yoke
    , part "setting_lever" "Setting lever" 5 Finish.steel settingLever
    , part "detent_spring" "Setting lever detent spring" 5 Finish.steel detentSpring
    , part "crown_lock" "Crown lock lever for the strike" 4 Finish.blued lockLever
    , part "yoke_stud" "Yoke stud" 5 Finish.steel (post yokeAt 4.95)
    , part "setting_lever_stud" "Setting lever stud" 5 Finish.steel (post settingLeverAt 4.95)
    , part "detent_spring_stud" "Detent spring stud" 5 Finish.steel (post detentStudAt 4.95)
    , part "crown_lock_stud" "Crown lock stud" 4 Finish.steel (post lockAt 4.32)
    ]



-- Motion


pulled : State -> Float
pulled s =
    toFloat (clamp 0 1 s.crown)


arborTurn : State -> Float
arborTurn s =
    tau * Barrel.turns * (1 - s.reserve)


{-| The winding wheels follow the wind, not the running drum: the ratchet's small creep is the click's.
-}
idlerAngle : State -> Float
idlerAngle s =
    -(Barrel.arborAngle s) * 84 / 22


upperAngle : State -> Float
upperAngle s =
    -(idlerAngle s) * 24 / 32


lowerAngle : State -> Float
lowerAngle s =
    -(upperAngle s) * 32 / 30


crownAngle : State -> Float
crownAngle s =
    -(lowerAngle s) * 30 / 36


{-| The staff shows the time of the module's minute hand.
-}
staffAngle : State -> Float
staffAngle s =
    Show.front (Show.minute s - Show.minute Model.rest)


cornerAngle : State -> Float
cornerAngle s =
    -(staffAngle s) * 32 / 14


{-| Winding pinion about the stem: 18 contrate teeth on the crown wheel to its 12.
-}
windingRoll : State -> Float
windingRoll s =
    crownAngle s * 18 / 12


rolling : List String
rolling =
    [ "stem", "sliding_pinion" ]


{-| Stem and sliding pinion about the stem: with the winding pinion when the crown is in, with the setting wheels
when it is out.
-}
roll : State -> Float
roll s =
    if s.crown == 0 then
        windingRoll s

    else
        cornerAngle s * 18 / 12


yokeAngle : Float
yokeAngle =
    -0.254


settingLeverAngle : Float
settingLeverAngle =
    asin (stemPull / 2.6)


lockAngle : State -> Float
lockAngle s =
    if s.strike /= Nothing && s.crown == 0 then
        0.25

    else
        0


pose : State -> List ( String, Pose )
pose s =
    let
        turned at a =
            Model.turn at a
    in
    [ ( "stem", Model.shift (pulled s * stemPull) 0 )
    , ( "sliding_pinion", Model.shift (pulled s * slidingTravel) 0 )
    , ( "crown_wheel", turned crownAt (crownAngle s) )
    , ( "winding_transfer_1", turned lowerTransferAt (lowerAngle s) )
    , ( "winding_transfer_2", turned upperTransferAt (upperAngle s) )
    , ( "crown_idler", turned idlerAt (idlerAngle s) )
    , ( "setting_corner", turned cornerAt (cornerAngle s) )
    , ( "setting_wheel_1", turned setting1 (staffAngle s) )
    , ( "setting_wheel_2", turned setting2 -(staffAngle s) )
    , ( "setting_wheel_3", turned setting3 (staffAngle s) )
    , ( "setting_wheel_4", turned setting4 -(staffAngle s) )
    , ( "centre_staff", turned ( 0, 0 ) (staffAngle s) )
    , ( "yoke", turned yokeAt (pulled s * yokeAngle) )
    , ( "setting_lever", turned settingLeverAt (pulled s * settingLeverAngle) )
    , ( "crown_lock", turned lockAt (lockAngle s) )
    ]


wheel : String -> String -> Point -> Int -> Float -> Float -> Float -> Wheel
wheel id arbor ( x, y ) teeth module_ z height =
    { id = id, arbor = arbor, x = x, y = y, teeth = teeth, module_ = module_, z = z, height = height }


wheels : List Wheel
wheels =
    [ wheel "idler_pinion" "crown_idler" idlerAt 22 Kit.ratchetModule 1.98 0.32
    , wheel "idler_wheel" "crown_idler" idlerAt 24 windingModule 2.75 0.3
    , wheel "transfer_2" "winding_transfer_2" upperTransferAt 32 windingModule 2.75 0.3
    , wheel "transfer_1" "winding_transfer_1" lowerTransferAt 30 windingModule 2.75 0.3
    , wheel "crown_spur" "crown_wheel" crownAt 36 windingModule 2.75 0.3
    , wheel "corner" "setting_corner" cornerAt 14 settingModule settingZ 0.27
    , wheel "setting_1" "setting_wheel_1" setting1 32 settingModule settingZ 0.27
    , wheel "setting_2" "setting_wheel_2" setting2 32 settingModule settingZ 0.27
    , wheel "setting_3" "setting_wheel_3" setting3 32 settingModule settingZ 0.27
    , wheel "setting_4" "setting_wheel_4" setting4 32 settingModule settingZ 0.27
    , wheel "staff_wheel" "centre_staff" ( 0, 0 ) 32 settingModule settingZ 0.27
    ]


meshes : List Mesh
meshes =
    [ ( "ratchet", "idler_pinion" )
    , ( "idler_wheel", "transfer_2" )
    , ( "transfer_2", "transfer_1" )
    , ( "transfer_1", "crown_spur" )
    , ( "corner", "setting_1" )
    , ( "setting_1", "setting_2" )
    , ( "setting_2", "setting_3" )
    , ( "setting_3", "setting_4" )
    , ( "setting_4", "staff_wheel" )
    ]


pivot : String -> Point -> Float -> Int -> Float -> Bool -> Pivot
pivot id ( x, y ) z side radius jewel =
    { id = id, x = x, y = y, z = z, side = side, radius = radius, jewel = jewel }


pivots : List Pivot
pivots =
    [ pivot "centre_back" ( 0, 0 ) 3.75 -1 0.2 True
    , pivot "centre_front" ( 0, 0 ) 7.55 1 0.35 True
    , pivot "idler_back" idlerAt 1.75 -1 0.2 False
    , pivot "idler_front" idlerAt 3.2 1 0.35 False
    , pivot "crown_wheel" crownAt 3.2 1 0.35 False
    , pivot "winding_transfer_1" lowerTransferAt 3.2 1 0.35 False
    , pivot "winding_transfer_2" upperTransferAt 3.2 1 0.35 False
    , pivot "setting_corner" cornerAt 3.2 -1 0.45 False
    , pivot "setting_wheel_1" setting1 3.75 -1 0.3 False
    , pivot "setting_wheel_2" setting2 3.75 -1 0.3 False
    , pivot "setting_wheel_3" setting3 3.75 -1 0.3 False
    , pivot "setting_wheel_4" setting4 3.75 -1 0.3 False
    , pivot "yoke_stud" yokeAt 3.75 -1 0.22 False
    , pivot "setting_lever_stud" settingLeverAt 3.75 -1 0.22 False
    , pivot "detent_spring_stud" detentStudAt 3.75 -1 0.22 False
    , pivot "crown_lock_stud" lockAt 3.75 -1 0.22 False
    ]
