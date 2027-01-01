module Base.Strike.Geometry exposing
    ( Item
    , Point
    , add
    , along
    , angleOf
    , arc
    , box
    , distance
    , dot
    , fixed
    , item
    , layer
    , minus
    , moving
    , perp
    , pin
    , pivots
    , plate
    , polar
    , prism
    , scale
    , shaft
    , sign
    , swing
    , tube
    , unit
    )

{-| Plane geometry and part helpers of the repeater. Angles are radians counter-clockwise from +x unless
the name says degrees.
-}

import Base.Strike.Kinematics as Kinematics
import Cad.Solid exposing (Solid(..))
import Gear
import Model exposing (Evidence, Part, Pivot, Pose, State)


type alias Point =
    ( Float, Float )


{-| A part and how it moves.
-}
type alias Item =
    { part : Part, pose : Maybe (State -> Pose) }


item : Int -> Int -> Evidence -> String -> String -> String -> Solid -> Part
item level color evidence source id name solid =
    { id = "strike_" ++ id, name = name, group = "Base.Strike", solid = solid, color = color, level = level, evidence = evidence, source = source }


fixed : Part -> Item
fixed p =
    Item p Nothing


moving : (State -> Pose) -> Part -> Item
moving f p =
    Item p (Just f)


{-| The shaft of the repeater.
-}
shaft : Point
shaft =
    ( -11.84, 0 )


{-| The ten planes on the shaft, 0.15 thick at a pitch of 0.17, from 5.78.
-}
layer : Int -> { z : Float, top : Float }
layer i =
    { z = 5.78 + 0.17 * toFloat i, top = 5.93 + 0.17 * toFloat i }


{-| `angle` in degrees.
-}
polar : Point -> Float -> Float -> Point
polar at radius angle =
    Gear.pointAt at radius (degrees angle)


add : Point -> Point -> Point
add ( a, b ) ( c, d ) =
    ( a + c, b + d )


minus : Point -> Point -> Point
minus ( a, b ) ( c, d ) =
    ( a - c, b - d )


scale : Float -> Point -> Point
scale k ( a, b ) =
    ( k * a, k * b )


dot : Point -> Point -> Float
dot ( a, b ) ( c, d ) =
    a * c + b * d


perp : Point -> Point
perp ( a, b ) =
    ( -b, a )


distance : Point -> Point -> Float
distance a b =
    let
        ( x, y ) =
            minus b a
    in
    sqrt (x * x + y * y)


unit : Point -> Point
unit p =
    scale (1 / distance ( 0, 0 ) p) p


{-| Direction from `a` to `b` in degrees.
-}
angleOf : Point -> Point -> Float
angleOf a b =
    let
        ( x, y ) =
            minus b a
    in
    atan2 y x * 180 / pi


{-| The point `d` from `a` towards `b`.
-}
along : Point -> Point -> Float -> Point
along a b d =
    add a (scale d (unit (minus b a)))


sign : Float -> Float
sign x =
    if x < 0 then
        -1

    else
        1


{-| +1 if turning counter-clockwise about `axis` takes `p` away from `from`.
-}
swing : Point -> Point -> Point -> Float
swing axis from p =
    sign (dot (perp (minus p axis)) (minus p from))


{-| Points of an arc, angles in degrees.
-}
arc : Point -> Float -> Float -> Float -> List Point
arc at radius from to =
    let
        n =
            max 1 (ceiling (abs (to - from) / 4))
    in
    List.map (\i -> polar at radius (from + (to - from) * toFloat i / toFloat n)) (List.range 0 n)


{-| A straight bar of width `w` from `a` (width `v`) to `b`.
-}
box : Point -> Float -> Point -> Float -> List Point
box a v b w =
    let
        n =
            unit (perp (minus b a))
    in
    [ add a (scale (-v / 2) n), add b (scale (-w / 2) n), add b (scale (w / 2) n), add a (scale (v / 2) n) ]


prism : Float -> Float -> List Point -> Solid
prism z top outline =
    Prism { outline = outline, holes = [], zMin = z, height = top - z }


plate : Float -> Float -> List ( Point, Float ) -> List Point -> Solid
plate z top bores outline =
    Gear.plate { outline = outline, holes = [], bores = bores, z = z, height = top - z }


pin : Point -> Float -> Float -> Float -> Solid
pin at radius z top =
    Gear.disc { at = at, z = z, height = top - z, radius = radius, bore = 0 }


tube : Point -> Float -> Float -> Float -> Float -> Solid
tube at bore radius z top =
    Gear.disc { at = at, z = z, height = top - z, radius = radius, bore = bore }


{-| The two ends of an arbor, for the plates.
-}
pivots : String -> Point -> Float -> Bool -> Float -> Float -> List Pivot
pivots id ( x, y ) radius jewel z top =
    [ Pivot ("strike_" ++ id ++ "_back") x y z -1 radius jewel
    , Pivot ("strike_" ++ id ++ "_front") x y top 1 radius jewel
    ]
