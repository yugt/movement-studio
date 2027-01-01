module Astro.Calendar.Follower exposing (Point, clearance, lift, rotate)

{-| A lever nose that must stay outside a star or cam: how far it is, and how far the lever has to swing out.
-}


type alias Point =
    ( Float, Float )


rotate : Point -> Float -> Point -> Point
rotate ( cx, cy ) a ( x, y ) =
    ( cx + (x - cx) * cos a - (y - cy) * sin a, cy + (x - cx) * sin a + (y - cy) * cos a )


segmentDistance : Point -> ( Point, Point ) -> Float
segmentDistance ( px, py ) ( ( ax, ay ), ( bx, by ) ) =
    let
        ( dx, dy ) =
            ( bx - ax, by - ay )

        t =
            clamp 0 1 (((px - ax) * dx + (py - ay) * dy) / max 1.0e-12 (dx * dx + dy * dy))
    in
    sqrt ((px - ax - t * dx) ^ 2 + (py - ay - t * dy) ^ 2)


edges : List Point -> List ( Point, Point )
edges polygon =
    List.map2 Tuple.pair polygon (List.drop 1 polygon ++ List.take 1 polygon)


{-| Gap between a round nose and a polygon, negative when they overlap.
-}
clearance : List Point -> ( Point, Float ) -> Float
clearance polygon ( ( px, py ) as p, radius ) =
    let
        sides =
            edges polygon

        crosses ( ( ax, ay ), ( bx, by ) ) =
            (ay > py) /= (by > py) && px < ax + (py - ay) / (by - ay) * (bx - ax)

        inside =
            modBy 2 (List.length (List.filter crosses sides)) == 1

        nearest =
            List.foldl (\e d -> min d (segmentDistance p e)) 1.0e9 sides
    in
    if inside then
        -nearest - radius

    else
        nearest - radius


{-| The smallest swing from 0 towards `sign` that frees every nose circle of the polygon.
-}
lift : { pivot : Point, sign : Float, noses : List ( Point, Float ) } -> List Point -> Float
lift f polygon =
    let
        free a =
            List.all (\( p, r ) -> clearance polygon ( rotate f.pivot (f.sign * a) p, r ) >= -0.001) f.noses

        search a =
            if free a || a > 0.8 then
                bisect (a - 0.02) a 7

            else
                search (a + 0.02)

        bisect low high n =
            if n == 0 then
                high

            else if free ((low + high) / 2) then
                bisect low ((low + high) / 2) (n - 1)

            else
                bisect ((low + high) / 2) high (n - 1)
    in
    if free 0 then
        0

    else
        f.sign * search 0.02
