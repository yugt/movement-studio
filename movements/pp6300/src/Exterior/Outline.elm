module Exterior.Outline exposing (Point, annulusSector, arcPoints, around, polar, rounded, smooth)

{-| Flat outlines for the outside of the watch. Bearings are degrees clockwise
from twelve.
-}


type alias Point =
    ( Float, Float )


polar : Point -> Float -> Float -> Point
polar ( x, y ) r bearing =
    ( x + r * sin (degrees bearing), y + r * cos (degrees bearing) )


{-| `steps` intervals from one bearing to another, both ends included.
-}
arcPoints : Point -> Float -> Float -> Float -> Int -> List Point
arcPoints at r from to steps =
    List.map (\i -> polar at r (from + (to - from) * toFloat i / toFloat steps)) (List.range 0 steps)


around : Point -> Float -> Int -> List Point
around at r n =
    List.map (\i -> polar at r (360 * toFloat i / toFloat n)) (List.range 0 (n - 1))


annulusSector : Point -> { inner : Float, outer : Float, from : Float, to : Float } -> List Point
annulusSector at o =
    let
        steps =
            max 2 (round (abs (o.to - o.from) / 5))
    in
    arcPoints at o.outer o.from o.to steps ++ arcPoints at o.inner o.to o.from steps


{-| Runs of points, each smooth (Catmull-Rom, `n` steps a span), joined by
corners. A closed outline is a list of runs whose last point meets the first.
-}
smooth : Int -> List (List Point) -> List Point
smooth n runs =
    let
        span ( ax, ay ) (( bx, by ) as b) (( cx, cy ) as c) ( dx, dy ) =
            List.map
                (\i ->
                    let
                        t =
                            toFloat i / toFloat n

                        f p0 p1 p2 p3 =
                            0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t * t * t)
                    in
                    ( f ax bx cx dx, f ay by cy dy )
                )
                (List.range 0 (n - 1))

        spans list =
            case list of
                a :: b :: c :: d :: rest ->
                    span a b c d ++ spans (b :: c :: d :: rest)

                _ ->
                    []

        run points =
            case ( points, List.reverse points ) of
                ( first :: _, last :: _ ) ->
                    spans (first :: points ++ [ last ])

                _ ->
                    []
    in
    List.concatMap run runs


{-| A rectangle with rounded corners, centred.
-}
rounded : Point -> Float -> Float -> Float -> List Point
rounded ( x, y ) width height r =
    let
        hx =
            width / 2 - r

        hy =
            height / 2 - r

        corner cx cy from =
            arcPoints ( x + cx, y + cy ) r from (from + 90) 5
    in
    corner hx hy 0 ++ corner hx -hy 90 ++ corner -hx -hy 180 ++ corner -hx hy 270
