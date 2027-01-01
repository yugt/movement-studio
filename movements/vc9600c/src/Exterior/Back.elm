module Exterior.Back exposing (meshes, parts, pivots, pose, wheels)

{-| The star face: two tinted sapphire discs, the rings round them, the 60-minute counter, the two
chronograph hands and the star counter on their arbors. Radii are those of docs/EXTERIOR.md; depths are
inferred. Lettering and scales are drawn by src/prints/back.js. See docs/BACK.md.
-}

import Base.Stars.Sidereal as Sidereal
import Cad.Solid exposing (Solid(..))
import Exterior.Back.Shape as Shape
import Finish
import Gear
import Layout
import Model exposing (Evidence(..), Mesh, Part, Pivot, Pose, State, Wheel)
import Show


centre : ( Float, Float )
centre =
    ( 0, 0 )


ring : { z : Float, height : Float, inner : Float, outer : Float } -> Solid
ring r =
    Gear.disc { at = centre, z = r.z, height = r.height, radius = r.outer, bore = r.inner }


part : String -> String -> Int -> Int -> Evidence -> String -> Solid -> Part
part id name color level evidence source solid =
    { id = id, name = name, group = "Exterior.Back", solid = solid, color = color, level = level, evidence = evidence, source = source }



-- Arbors: the chronograph pin runs inside the split-seconds tube.


pinRadius : Float
pinRadius =
    0.3


tube : { bore : Float, outer : Float }
tube =
    { bore = 0.38, outer = 0.55 }


{-| The lower disc stands still and clears the chart's pipe.
-}
shadeBore : Float
shadeBore =
    Sidereal.chartBore + 0.05


blade : { z : Float, from : Float, root : Float } -> Solid
blade b =
    Gear.plate
        { outline = Shape.hand { from = b.from, length = 11.45, root = b.root, tip = 0.14 }
        , holes = []
        , bores = []
        , z = b.z
        , height = 0.08
        }


chronoHand : Solid
chronoHand =
    Gear.union
        [ blade { z = -0.54, from = 0.35, root = 0.42 }
        , ring { z = -0.54, height = 0.08, inner = 0, outer = 0.5 }
        , ring { z = -0.62, height = 1.67, inner = 0, outer = pinRadius }
        , ring { z = -0.62, height = 0.08, inner = 0, outer = 0.4 }
        ]


splitHand : Solid
splitHand =
    Gear.union
        [ blade { z = -0.24, from = 0.6, root = 0.44 }
        , ring { z = -0.24, height = 0.08, inner = tube.bore, outer = 0.8 }
        , ring { z = -0.36, height = 1.41, inner = tube.bore, outer = tube.outer }
        ]



-- Rings


{-| Holes of the skeleton, at their places when the counter stands at 0 (photo). It stays under
`Layout.backRings`, where the base turns its toothed rings.
-}
counterDisc : Solid
counterDisc =
    let
        axis =
            Layout.counterAxis

        hole a =
            Shape.slot axis { inner = 1.15, outer = 2.35, from = a - 21, to = a + 21 }
    in
    Gear.plate
        { outline = Gear.circle axis 4.54 120
        , holes = List.map hole [ 11, 101, 191, 281 ]
        , bores = [ ( axis, 0.5 ) ]
        , z = 0.5
        , height = 0.16
        }


{-| The round window lets the counter be read at 12.
-}
monthRing : Solid
monthRing =
    Cut (ring { z = 0.02, height = 0.28, inner = 15.1, outer = 17.02 })
        [ Gear.disc { at = Layout.counterAxis, z = 0, height = 0.4, radius = 4.62, bore = 0 } ]


reserveCover : Solid
reserveCover =
    Cut (ring { z = -0.25, height = 0.2, inner = 16.98, outer = 18.6 })
        [ Gear.plate
            { outline = Shape.slot centre { inner = 17.15, outer = 17.9, from = 96.5, to = 264.8 }
            , holes = []
            , bores = []
            , z = -0.3
            , height = 0.3
            }
        ]


parts : List Part
parts =
    [ part "back-chrono-hand" "Chronograph seconds hand and pinion pipe" Finish.plain 0 Photo "press picture; section inferred" chronoHand
    , part "back-triangle-disc"
        "Star counter triangle disc"
        Finish.black
        1
        Photo
        "press picture"
        (ring { z = -0.44, height = 0.06, inner = pinRadius, outer = 1.55 })
    , part "back-star-disc"
        "Star counter hour disc"
        Finish.black
        2
        Photo
        "press picture"
        (ring { z = -0.36, height = 0.08, inner = tube.outer, outer = 2.55 })
    , part "back-split-hand" "Split-seconds hand and tube" Finish.plain 3 Photo "press picture; section inferred" splitHand
    , part "back-reserve-cover"
        "Power-reserve channel ring"
        Finish.black
        4
        Photo
        "press picture"
        reserveCover
    , part "back-sky-disc"
        "Sky chart, tinted sapphire disc"
        Finish.crystal
        5
        Official
        "published: two superimposed tinted sapphire discs; radius measured"
        (ring { z = 0.1, height = 0.12, inner = Sidereal.chartBore, outer = 11.35 })
    , part "back-sky-bezel"
        "White segmented ring with red edge"
        Finish.white
        5
        Photo
        "press picture"
        (ring { z = 0.02, height = 0.4, inner = 11.4, outer = 12.06 })
    , part "back-hour-ring"
        "Sky-hours ring, sapphire"
        Finish.crystal
        5
        Photo
        "press picture; fixed is inferred"
        (ring { z = 0.05, height = 0.12, inner = 12.07, outer = 13.58 })
    , part "back-seconds-ring"
        "Chronograph seconds ring"
        Finish.white
        5
        Photo
        "press picture"
        (ring { z = 0.02, height = 0.28, inner = 13.59, outer = 15.09 })
    , part "back-month-ring" "Month ring" Finish.silvered 5 Photo "press picture; fixed is inferred" monthRing
    , part "back-shade-disc"
        "Horizon shade, tinted sapphire disc"
        Finish.crystal
        6
        Inferred
        "second disc of the pair; taken as fixed to Geneva's horizon"
        (ring { z = 0.3, height = 0.12, inner = shadeBore, outer = 11.35 })
    , part "back-reserve-disc"
        "Power-reserve disc, green and red"
        Finish.plain
        7
        Inferred
        "one turning disc behind the channel"
        (ring { z = 0.35, height = 0.15, inner = 16.9, outer = 18.05 })
    , part "back-counter-disc" "Chronograph 60-minute counter disc" Finish.white 8 Photo "press picture; depth inferred" counterDisc
    ]


pose : State -> List ( String, Pose )
pose s =
    let
        turned about degrees_ =
            Model.turn about (Show.back degrees_)

        chrono =
            turned centre (Show.chrono s)

        split =
            turned centre (Show.split s)
    in
    [ ( "back-chrono-hand", chrono )
    , ( "back-triangle-disc", chrono )
    , ( "back-split-hand", split )
    , ( "back-star-disc", split )

    -- Show.sky counts counter-clockwise, and the counter's figures rise clockwise past a fixed index.
    , ( "back-sky-disc", turned centre (Show.sky Model.rest - Show.sky s) )
    , ( "back-counter-disc", turned Layout.counterAxis -(Show.counter s) )
    , ( "back-reserve-disc", turned centre (Show.reserve s - Show.reserve Model.rest) )
    ]


{-| The arbors come from the movement; none is carried by this module.
-}
pivots : List Pivot
pivots =
    []


wheels : List Wheel
wheels =
    []


meshes : List Mesh
meshes =
    []
