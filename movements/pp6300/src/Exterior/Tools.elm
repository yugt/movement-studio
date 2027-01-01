module Exterior.Tools exposing (alongX, alongY, box, radial, sawtooth)

{-| Solids laid along the case's flank.
-}

import Cad.Solid exposing (Solid(..))
import Exterior.Outline as Outline exposing (Point)
import Kit exposing (span)


{-| A solid built up the z axis, laid along x: its z becomes x, its x becomes
`z` less itself, and y stays.
-}
alongX : Float -> Solid -> Solid
alongX =
    AlongX


{-| A round bar along x.
-}
radial : { y : Float, z : Float, from : Float, to : Float, radius : Float } -> Solid
radial o =
    alongX o.z (Kit.disc ( 0, o.y ) (span o.from o.to) o.radius)


{-| A round bar along y.
-}
alongY : { x : Float, z : Float, from : Float, to : Float, radius : Float } -> Solid
alongY o =
    Transform { x = 0, y = 0, z = 0, rz = pi / 2, solid = radial { y = -o.x, z = o.z, from = o.from, to = o.to, radius = o.radius } }


box : ( Float, Float ) -> ( Float, Float ) -> ( Float, Float ) -> Solid
box ( x0, x1 ) ( y0, y1 ) ( z0, z1 ) =
    Kit.prism (span z0 z1) { outline = [ ( x0, y0 ), ( x1, y0 ), ( x1, y1 ), ( x0, y1 ) ], windows = [], holes = [] }


{-| A toothed circle: `n` points at `outer` with a groove at `inner` between.
-}
sawtooth : Int -> Float -> Float -> List Point
sawtooth n outer inner =
    List.concatMap
        (\i ->
            let
                b =
                    360 * toFloat i / toFloat n
            in
            [ Outline.polar ( 0, 0 ) outer b, Outline.polar ( 0, 0 ) inner (b + 180 / toFloat n) ]
        )
        (List.range 0 (n - 1))
