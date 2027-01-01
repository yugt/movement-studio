module Exterior.Case.Shell exposing (parts)

{-| Bezel, case middle, case back with its screws, crystals and gaskets.

Heights: the front crystal tops out at 13.7 and the back is flat at -1.29, which is the published 14.99.
The split between bezel, middle and back follows the side view within its 0.8 error.

-}

import Cad.Solid exposing (Solid(..))
import Exterior.Case.Controls as Controls
import Exterior.Case.Shape exposing (part, polar, ring)
import Finish
import Gear
import Model exposing (Evidence(..), Part)


{-| Back screws: eight on radius 21.47, every 45 degrees.
-}
screwAngles : List Float
screwAngles =
    List.map (\i -> toFloat i * 45) (List.range 0 7)


screwSeat : Float
screwSeat =
    -0.52


screw : Int -> Float -> Part
screw i a =
    part ("case_screw_" ++ String.fromInt (i + 1))
        ("Case back screw " ++ String.fromInt (i + 1))
        Finish.whiteGold
        0
        Photo
        "Swisswatches movement-2, aBlogtoWatch WW25-7"
        (Gear.screw { at = polar 21.47 a, z = screwSeat, side = -1, head = 0.8, shank = 0.45, length = 2.4, slot = degrees (toFloat (modBy 5 (i * 3)) * 37) })


boreAt : Float -> Float -> Float -> Float -> Solid
boreAt radius from to a =
    let
        ( x, y ) =
            polar 21.47 a
    in
    Cylinder { x = x, y = y, zMin = from, height = to - from, radius = radius, bore = 0 }


caseBack : Part
caseBack =
    part "case_back"
        "Case back"
        Finish.whiteGold
        1
        Photo
        "aBlogtoWatch WW25-7; heights Swisswatches movement-2"
        (Cut
            (ring
                [ ( 19.05, -1.29 )
                , ( 20.9, -1.29 )
                , ( 21.5, -1.07 )
                , ( 22.0, -0.65 )
                , ( 22.3, 0.0 )
                , ( 22.3, 1.4 )
                , ( 20.95, 1.4 )
                , ( 20.95, 1.2 )
                , ( 20.7, 1.2 )
                , ( 20.7, 1.4 )
                , ( 19.2, 1.4 )
                , ( 19.2, -0.69 )
                , ( 19.05, -0.69 )
                ]
            )
            (List.map (boreAt 0.82 -2 screwSeat) screwAngles
                ++ List.map (boreAt 0.45 (screwSeat - 0.1) 1.5) screwAngles
                ++ [ Controls.selectorPocket ]
            )
        )


caseMiddle : Part
caseMiddle =
    part "case_middle"
        "Case middle"
        Finish.whiteGold
        4
        Photo
        "Swisswatches movement-2; bore and gong recess from docs/DESIGN.md"
        -- The pockets go in as one tool: cut one after another, Open CASCADE returns an empty shape.
        (Cut
            (Cut
                (ring
                    [ ( 18.1, 1.4 )
                    , ( 22.3, 1.4 )
                    , ( 22.3, 9.3 )
                    , ( 21.9, 9.3 )
                    , ( 21.9, 9.65 )
                    , ( 22.3, 9.65 )
                    , ( 22.3, 9.9 )
                    , ( 18.1, 9.9 )
                    , ( 18.1, 6.55 )
                    , ( 19.75, 6.55 )
                    , ( 19.75, 3.95 )
                    , ( 18.1, 3.95 )
                    ]
                )
                [ Fuse (List.map (boreAt 0.45 1.3 (screwSeat + 2.4)) screwAngles ++ Controls.pockets) ]
            )
            [ Fuse Controls.passages ]
        )


bezel : Part
bezel =
    part "case_bezel"
        "Bezel"
        Finish.whiteGold
        6
        Photo
        "aBlogtoWatch WW25-4, -9: polished from radius 20.5 to 22.5, a groove inside its outer lip"
        (ring
            ([ ( 19.95, 9.9 ), ( 22.5, 9.9 ), ( 22.5, 10.55 ) ]
                -- The groove reads dark or bright with the light, so it is polished metal, not a black surface.
                ++ Gear.bezier 12 ( 22.35, 10.7 ) ( 21.9, 10.35 ) ( 21.75, 11.0 ) ( 21.8, 11.7 )
                ++ List.drop 1 (Gear.bezier 12 ( 21.8, 11.7 ) ( 21.75, 12.5 ) ( 21.2, 13.02 ) ( 20.5, 12.97 ))
                ++ [ ( 20.4, 12.78 ), ( 19.95, 12.78 ) ]
            )
        )


crystals : List Part
crystals =
    [ part "case_crystal_front"
        "Front sapphire crystal"
        Finish.crystal
        8
        Inferred
        "domed to reach the published 14.99 mm"
        (ring
            [ ( 0, 12.92 )
            , ( 8, 12.89 )
            , ( 14, 12.8 )
            , ( 17.5, 12.7 )
            , ( 19.7, 12.6 )
            , ( 19.7, 12.95 )
            , ( 19.2, 13.12 )
            , ( 17, 13.42 )
            , ( 12, 13.61 )
            , ( 6, 13.68 )
            , ( 0, 13.7 )
            ]
        )
    , part "case_gasket_front"
        "Front crystal gasket"
        Finish.black
        7
        Inferred
        "a crystal needs a seal"
        (ring [ ( 19.7, 12.6 ), ( 19.95, 12.6 ), ( 19.95, 12.78 ), ( 19.7, 12.78 ) ])
    , part "case_crystal_back"
        "Back sapphire crystal"
        Finish.crystal
        2
        Photo
        "edge read in aBlogtoWatch WW25-7; 0.6 thick as reported"
        (ring [ ( 0, -1.29 ), ( 18.9, -1.29 ), ( 18.9, -0.69 ), ( 0, -0.69 ) ])
    , part "case_gasket_back"
        "Back crystal gasket"
        Finish.black
        3
        Inferred
        "a crystal needs a seal"
        (ring [ ( 18.9, -1.2 ), ( 19.05, -1.2 ), ( 19.05, -0.69 ), ( 18.9, -0.69 ) ])
    , part "case_gasket_middle"
        "Case back gasket"
        Finish.black
        3
        Inferred
        "a case back needs a seal"
        (ring [ ( 20.7, 1.2 ), ( 20.95, 1.2 ), ( 20.95, 1.4 ), ( 20.7, 1.4 ) ])
    ]


parts : List Part
parts =
    bezel :: caseMiddle :: caseBack :: crystals ++ List.indexedMap screw screwAngles
