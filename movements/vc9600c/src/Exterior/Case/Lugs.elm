module Exterior.Case.Lugs exposing (parts)

{-| The four lugs, the strap bars and a short stub of strap at each end.

A lug is its side profile extruded square to its outer face, so that the sharp bevel follows the curved top,
then trimmed to the measured plan outline and to the case.

-}

import Cad.Solid exposing (Solid(..))
import Exterior.Case.Shape exposing (corners, part, rounded)
import Finish
import Model exposing (Evidence(..), Part)


barY : Float
barY =
    25


barZ : Float
barZ =
    3.2


{-| Angle of the outer face from the y axis.
-}
splay : Float
splay =
    degrees 11.1


{-| (side, end): (1, 1) is the upper left lug, as measured; the others mirror it.
-}
lug : ( String, Float, Float ) -> Part
lug ( name, side, end ) =
    let
        -- (y, z) in the profile to the extrusion plane of AlongX
        p ( y, z ) =
            ( -z, end * y )

        profile =
            rounded
                { loop =
                    List.map (List.map p)
                        [ [ ( 12, 9.75 ), ( 18.5, 9.85 ), ( 23, 7.9 ) ]

                        -- the slanted end is one flat face, so that the bevel runs cleanly to the tip
                        , [ ( 25.25, 3.8 ) ]
                        , [ ( 25.25, 2.3 ) ]
                        , [ ( 24.55, 1.0 ), ( 22.5, 1.6 ), ( 19, 2.1 ) ]
                        , [ ( 12, 2.1 ) ]
                        ]
                , bores = []
                , from = min (-17.65 * side) (-8.5 * side)
                , to = max (-17.65 * side) (-8.5 * side)
                , bevel = 0.5
                }

        plan =
            List.map (\( x, y ) -> ( side * x, end * y ))
                [ ( -10.118, 15 ), ( -10.118, 27.459 ), ( -10.808, 27.735 ), ( -12.118, 27.632 ), ( -12.68, 27.12 ), ( -14.438, 18.151 ), ( -13.876, 17.565 ), ( -12, 15 ) ]
    in
    part ("case_lug_" ++ String.replace " " "_" name)
        ("Lug " ++ name)
        Finish.whiteGold
        4
        Photo
        "outline from aBlogtoWatch WW25-4; side curve from the three-quarter views"
        (Cut (Transform { x = 0, y = 0, z = 0, rz = -splay * side * end, solid = AlongX 0 profile })
            [ Prism { outline = corners ( -30, -40 ) ( 30, 40 ), holes = [ plan ], zMin = -3, height = 16 }
            , Cylinder { x = 0, y = 0, zMin = -3, height = 16, radius = 22.3, bore = 0 }
            , bar end
            ]
        )


bar : Float -> Solid
bar end =
    Transform
        { x = 0
        , y = barY * end
        , z = 0
        , rz = 0
        , solid = TurnedX { profile = [ ( 0, -10.7 ), ( 0.75, -10.7 ), ( 0.75, 10.7 ), ( 0, 10.7 ) ], z = barZ }
        }


strapBar : ( String, Float ) -> Part
strapBar ( name, end ) =
    part ("case_strap_bar_" ++ name) ("Strap bar " ++ name) Finish.whiteGold 5 Inferred "holds the strap" (bar end)


{-| Black textile with green stitching, wrapped round the bar.
-}
strap : ( String, Float ) -> List Part
strap ( name, end ) =
    let
        p ( y, z ) =
            ( -z, end * y )

        body =
            rounded
                { loop =
                    List.map (List.map p)
                        [ [ ( 25, 4.8 ), ( 28, 5.0 ), ( 32, 4.2 ) ]
                        , [ ( 35, 2.2 ) ]
                        , [ ( 35, 0.2 ), ( 32, 1.6 ), ( 28, 1.7 ) ]
                        , [ ( 25, 1.6 ), ( 22.9, 1.6 ), ( 22.9, 4.8 ) ]
                        ]
                , bores = []
                , from = -9.95
                , to = 9.95
                , bevel = 0.4
                }

        stitch ( edge, x ) ( face, lift, curve ) =
            strapPart ("case_stitch_" ++ name ++ "_" ++ face ++ "_" ++ edge)
                ("Strap stitching " ++ name ++ " " ++ face ++ " " ++ edge)
                0x00299262
                (Wire
                    { segments = [ List.map (\( y, z ) -> ( x, end * y, z + lift )) curve ]
                    , radius = 0.27
                    }
                )

        faces =
            [ ( "outer", 0.33, [ ( 25, 4.8 ), ( 28, 5.0 ), ( 32, 4.2 ), ( 35, 2.2 ) ] )
            , ( "inner", -0.32, [ ( 25, 1.6 ), ( 28, 1.7 ), ( 32, 1.6 ), ( 35, 0.2 ) ] )
            ]
    in
    strapPart ("case_strap_" ++ name) ("Strap end " ++ name) 0x00202124 (Cut (AlongX 0 body) [ bar end ])
        :: List.concatMap (\edge -> List.map (stitch edge) faces) [ ( "left", -8.3 ), ( "right", 8.3 ) ]


strapPart : String -> String -> Int -> Solid -> Part
strapPart id name color solid =
    let
        made =
            part id name color 5 Photo "press pictures: black woven textile, green stitching; length cut short" solid
    in
    { made | group = "Strap" }


parts : List Part
parts =
    let
        ends =
            [ ( "top", 1 ), ( "bottom", -1 ) ]
    in
    List.map lug [ ( "upper left", 1, 1 ), ( "upper right", -1, 1 ), ( "lower left", 1, -1 ), ( "lower right", -1, -1 ) ]
        ++ List.map strapBar ends
        ++ List.concatMap strap ends
