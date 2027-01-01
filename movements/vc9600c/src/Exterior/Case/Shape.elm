module Exterior.Case.Shape exposing (at, corners, part, polar, radial, radialPrism, ring, rounded, sector)

{-| Helpers for the case. Angles here are degrees clockwise from 12 as seen on the civil face,
as in measurements/exterior.json.
-}

import Cad.Solid exposing (Solid(..))
import Model exposing (Evidence, Part)


part : String -> String -> Int -> Int -> Evidence -> String -> Solid -> Part
part id name color level evidence source solid =
    { id = id, name = name, group = "Exterior.Case", solid = solid, color = color, level = level, evidence = evidence, source = source }


polar : Float -> Float -> ( Float, Float )
polar r a =
    ( r * sin (degrees a), r * cos (degrees a) )


{-| Solid of revolution about the case axis from (radius, z) points.
-}
ring : List ( Float, Float ) -> Solid
ring profile =
    Revolve { x = 0, y = 0, z = 0, profile = profile }


{-| Turn a solid built along +x to point at the given angle.
-}
at : Float -> Solid -> Solid
at a solid =
    Transform { x = 0, y = 0, z = 0, rz = degrees (90 - a), solid = solid }


{-| Solid of revolution about the radial line at angle `a` and height `z`, from (radius, distance) points.
-}
radial : Float -> Float -> List ( Float, Float ) -> Solid
radial a z profile =
    at a (TurnedX { profile = profile, z = z })


{-| An outline of (sideways, up) points, seen from outside, run along the radial line from `from` to `to`.
-}
radialPrism : Float -> Float -> ( Float, Float ) -> List ( Float, Float ) -> Solid
radialPrism a z ( from, to ) outline =
    at a
        (AlongX z
            (Prism
                { outline = List.map (\( side, up ) -> ( -up, side )) outline
                , holes = []
                , zMin = from
                , height = to - from
                }
            )
        )


{-| An annular sector between two angles (`a` < `b`) and two heights.
-}
sector : { r0 : Float, r1 : Float, a : Float, b : Float, z0 : Float, z1 : Float } -> Solid
sector s =
    let
        n =
            max 2 (ceiling ((s.b - s.a) / 2))

        arc r =
            List.map (\i -> polar r (s.a + (s.b - s.a) * toFloat i / toFloat n)) (List.range 0 n)
    in
    Prism { outline = arc s.r1 ++ List.reverse (arc s.r0), holes = [], zMin = s.z0, height = s.z1 - s.z0 }


{-| The four corners of a rectangle.
-}
corners : ( Float, Float ) -> ( Float, Float ) -> List ( Float, Float )
corners ( x0, y0 ) ( x1, y1 ) =
    [ ( x0, y0 ), ( x1, y0 ), ( x1, y1 ), ( x0, y1 ) ]


{-| A closed loop of Bezier segments (start point and controls) extruded, its end faces chamfered.
-}
rounded : { loop : List (List ( Float, Float )), bores : List ( ( Float, Float ), Float ), from : Float, to : Float, bevel : Float } -> Solid
rounded p =
    Profile { loops = [ p.loop ], bores = p.bores, zMin = p.from, height = p.to - p.from, bevel = p.bevel }
