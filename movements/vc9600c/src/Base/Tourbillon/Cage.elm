module Base.Tourbillon.Cage exposing (cockScrews, fixed, turning)

{-| The cage frame (drive wheel, cross, pillars, front plate, arbors) and the fixed wheel it rolls on.
-}

import Base.Tourbillon.Geometry as G
import Base.Tourbillon.Part exposing (inferred, photo)
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Model exposing (Part)


screw : { at : Point, z : Float, side : Int, head : Float, shank : Float, length : Float } -> Solid
screw s =
    Gear.screw { at = s.at, z = s.z, side = s.side, head = s.head, shank = s.shank, length = s.length, slot = 0.7 }


cylinder : Point -> G.Band -> Float -> Solid
cylinder at b radius =
    Gear.disc { at = at, z = b.z, height = b.h, radius = radius, bore = 0 }


{-| A drill through the band.
-}
hole : Point -> G.Band -> Float -> Solid
hole at b radius =
    Gear.disc { at = at, z = b.z - 0.01, height = b.h + 0.02, radius = radius, bore = 0 }



-- Drive wheel and what is screwed on its back


hubScrews : List Point
hubScrews =
    List.map (\a -> Gear.pointAt G.axis 0.85 (degrees a)) [ 20, 135, 225, 315 ]


commaScrews : List Point
commaScrews =
    [ Gear.pointAt G.axis 1.2 (degrees 78), Gear.pointAt G.axis 2.45 (degrees 45) ]


{-| Six spokes. The sector under the steel counterpoise stays solid but for one round opening.
-}
driveWheel : Solid
driveWheel =
    let
        window i =
            let
                ( from, to ) =
                    ( degrees (15 + 60 * toFloat i), degrees (75 + 60 * toFloat i) )

                arc r =
                    let
                        inset =
                            asin (0.14 / r)
                    in
                    List.map (\k -> Gear.pointAt G.axis r (from + inset + (to - from - 2 * inset) * toFloat k / 8)) (List.range 0 8)
            in
            arc 1.45 ++ List.reverse (arc 3.4)
    in
    Gear.plate
        { outline = Gear.toothOutline { teeth = G.driveTeeth, module_ = 0.078, phase = 0 } G.axis
        , holes = List.map window (List.range 1 5)
        , bores =
            ( G.axis, 0.3 )
                :: ( Gear.pointAt G.axis 2.9 (degrees 68), 0.34 )
                :: List.map (\p -> ( p, 0.1 )) (hubScrews ++ commaScrews)
                ++ List.map (\a -> ( Gear.pointAt G.axis 0.95 (degrees a), 0.13 )) [ 180, 270 ]
        , z = G.drive.z
        , height = G.drive.h
        }


comma : Solid
comma =
    let
        b =
            G.band 1.72 G.drive.z
    in
    Cut
        (Gear.lever
            { path = [ ( Gear.pointAt G.axis 1.15 (degrees 90), 0.55 ), ( Gear.pointAt G.axis 1.5 (degrees 66), 0.75 ), ( Gear.pointAt G.axis 2.45 (degrees 45), 0.8 ) ]
            , bores = []
            , z = b.z
            , height = b.h
            }
        )
        (List.map (\p -> hole p b 0.1) commaScrews)



-- Cross, pillars, front plate


{-| One arm of the Maltese cross: a skeleton V with its two points at 4.98 from the axis.
-}
crossArm : Float -> Solid
crossArm angle =
    let
        turned ( u, v ) =
            G.at (u * cos angle - v * sin angle) (u * sin angle + v * cos angle)
    in
    Gear.plate
        { outline = List.map turned [ ( 0.6, -0.2 ), ( 4.75, -1.5 ), ( 4, 0 ), ( 4.75, 1.5 ), ( 0.6, 0.2 ) ]
        , holes = [ List.map turned [ ( 1.8, 0 ), ( 4.3, -1.05 ), ( 3.72, 0 ), ( 4.3, 1.05 ) ] ]
        , bores = []
        , z = G.cross.z
        , height = G.cross.h
        }


pillarAxes : List Point
pillarAxes =
    [ G.at G.pillarRadius 0, G.at -G.pillarRadius 0 ]


{-| The back pillar screws are sunk flush: the chronograph coupling wheels pass just behind.
-}
cross : Solid
cross =
    let
        boss =
            G.band 2.1 (G.cross.z + G.cross.h)
    in
    Cut
        (Fuse
            (cylinder G.axis boss 1.25
                :: List.map (\i -> crossArm (pi / 2 * toFloat i)) (List.range 0 3)
                ++ List.map (\p -> cylinder p G.cross 0.5) pillarAxes
            )
        )
        (hole G.axis boss 0.22
            :: List.map (\p -> hole p boss 0.1) hubScrews
            ++ List.concatMap (\p -> [ hole p G.cross 0.12, hole p (G.band G.cross.z 2.33) 0.3 ]) pillarAxes
        )


pillar : Point -> Solid
pillar at =
    let
        b =
            G.band (G.cross.z + G.cross.h) G.frontPlate.z
    in
    Cut (cylinder at b 0.3)
        [ hole at (G.band b.z 2.8) 0.12, hole at (G.band 3.3 G.frontPlate.z) 0.12 ]


leverPosts : List Point
leverPosts =
    [ G.at 1.55 -2.2, G.at -1.55 -2.2 ]


frontPlate : Solid
frontPlate =
    let
        b =
            G.frontPlate

        slab outline =
            Gear.plate { outline = List.map (\( x, y ) -> G.at x y) outline, holes = [], bores = [], z = b.z, height = b.h }
    in
    Cut
        (Fuse
            (cylinder G.axis b 0.85
                :: slab [ ( -4.35, -0.35 ), ( 4.35, -0.35 ), ( 4.35, 0.35 ), ( -4.35, 0.35 ) ]
                :: slab [ ( -0.55, -0.3 ), ( -1.95, -2 ), ( -1.95, -2.5 ), ( -0.45, -3.5 ), ( 0.45, -3.5 ), ( 1.95, -2.5 ), ( 1.95, -2 ), ( 0.55, -0.3 ) ]
                :: List.map (\p -> cylinder p b 0.5) pillarAxes
            )
        )
        (List.map (\p -> hole p b 0.22) [ G.axis, G.palletAxis, G.escapeAxis ]
            ++ List.map (\p -> hole p b 0.12) pillarAxes
            ++ List.map (\p -> hole p b 0.07) leverPosts
        )


{-| Fixed in the front plate, through the fixed wheel, to the pinion that the third wheel turns.
-}
frontArbor : Solid
frontArbor =
    let
        from =
            G.frontPlate.z + G.frontPlate.h

        to =
            G.cagePinion.z + G.cagePinion.h
    in
    Gear.union
        [ Gear.arbor G.axis from [ ( 0.08, 0.5 ), ( to - from - 0.08, 0.22 ), ( 5.35 - to, 0.14 ) ]
        , Gear.pinion { at = G.axis, z = G.cagePinion.z, height = G.cagePinion.h, leaves = G.cagePinionLeaves, module_ = G.cagePinionModule, phase = 0, bore = 0.2 }
        ]



-- The fixed wheel and its cock


fixedScrews : List Point
fixedScrews =
    List.map (\a -> Gear.pointAt G.axis 2.2 (degrees a)) [ 210, 270, 330 ]


cockScrews : List Point
cockScrews =
    [ G.at 0.75 -4.65, G.at -0.75 -4.65 ]


fixedWheel : Solid
fixedWheel =
    Gear.plate
        { outline = Gear.toothOutline { teeth = G.fixedTeeth, module_ = G.fixedModule, phase = 0 } G.axis
        , holes = []
        , bores = ( G.axis, 0.35 ) :: List.map (\p -> ( p, 0.12 )) fixedScrews
        , z = G.fixedWheel.z
        , height = G.fixedWheel.h
        }


{-| A crescent on the half of the fixed wheel away from the third wheel, and an arm out to 6 o'clock
that rises to the main plate beyond the escape pinion's circle.
-}
cock : Solid
cock =
    let
        b =
            G.fixedCock

        crescent =
            let
                arc r =
                    List.map (\k -> Gear.pointAt G.axis r (degrees (195 + 150 * toFloat k / 24))) (List.range 0 24)
            in
            Gear.plate { outline = arc 2.6 ++ List.reverse (arc 1.5), holes = [], bores = [], z = b.z, height = b.h }

        slab x y0 y1 z height =
            Gear.plate { outline = [ G.at -x y0, G.at x y0, G.at x y1, G.at -x y1 ], holes = [], bores = [], z = z, height = height }
    in
    Cut
        (Fuse
            [ crescent
            , slab 0.5 -4.6 -2.4 b.z b.h
            , slab 1.1 -5 -4.3 b.z (G.plateBack - b.z)
            ]
        )
        (List.map (\p -> hole p b 0.12) fixedScrews
            ++ List.map (\p -> hole p (G.band b.z G.plateBack) 0.14) cockScrews
        )


turning : List Part
turning =
    [ photo "drive-wheel" "Cage wheel, 100 teeth" Finish.brushedGold 2 driveWheel
    , photo "counterpoise" "Steel counterpoise on the cage wheel" Finish.steel 1 comma
    , inferred "back-arbor" "Rear cage pivot" Finish.steel 1 (Gear.arbor G.axis 1.45 [ ( 0.25, 0.12 ), ( 0.15, 0.55 ), ( G.drive.h, 0.3 ) ])
    , photo "cross" "Maltese-cross cage" Finish.steel 3 cross
    ]
        ++ List.indexedMap (\i p -> photo ("hub-screw-" ++ String.fromInt (i + 1)) "Cage wheel screw" Finish.steel 0 (screw { at = p, z = G.drive.z, side = -1, head = 0.28, shank = 0.1, length = 0.5 })) hubScrews
        ++ List.indexedMap (\i p -> photo ("counterpoise-screw-" ++ String.fromInt (i + 1)) "Counterpoise screw" Finish.steel 0 (screw { at = p, z = 1.72, side = -1, head = 0.28, shank = 0.1, length = 0.28 })) commaScrews
        ++ List.indexedMap (\i p -> inferred ("pillar-" ++ String.fromInt (i + 1)) "Cage pillar" Finish.steel 5 (pillar p)) pillarAxes
        ++ List.indexedMap (\i p -> photo ("pillar-screw-back-" ++ String.fromInt (i + 1)) "Rear pillar screw" Finish.steel 0 (screw { at = p, z = 2.33, side = -1, head = 0.3, shank = 0.12, length = 0.47 })) pillarAxes
        ++ List.indexedMap (\i p -> inferred ("pillar-screw-front-" ++ String.fromInt (i + 1)) "Front pillar screw" Finish.steel 11 (screw { at = p, z = 3.8, side = 1, head = 0.26, shank = 0.12, length = 0.5 })) pillarAxes
        ++ inferred "front-plate" "Front cage bridge" Finish.brushed 10 frontPlate
        :: List.indexedMap (\i p -> inferred ("lever-cock-screw-" ++ String.fromInt (i + 1)) "Lever cock screw" Finish.steel 11 (screw { at = p, z = 3.8, side = 1, head = 0.14, shank = 0.07, length = 0.45 })) leverPosts
        ++ [ inferred "cage-pinion" "Cage pinion, 12 leaves" Finish.steel 13 frontArbor ]


fixed : List Part
fixed =
    photo "fixed-wheel" "Fixed wheel, 72 teeth" Finish.brushedGold 12 fixedWheel
        :: inferred "fixed-cock" "Fixed-wheel cock" Finish.brushed 14 cock
        :: List.indexedMap (\i p -> photo ("fixed-screw-" ++ String.fromInt (i + 1)) "Fixed wheel screw" Finish.steel 15 (screw { at = p, z = 4.28, side = 1, head = 0.25, shank = 0.12, length = 0.32 })) fixedScrews
        ++ List.indexedMap (\i p -> inferred ("cock-screw-" ++ String.fromInt (i + 1)) "Fixed-wheel cock screw" Finish.steel 13 (screw { at = p, z = G.fixedCock.z, side = -1, head = 0.22, shank = 0.14, length = 1.18 })) cockScrews
