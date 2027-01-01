module Strike.Follow exposing
    ( angleOf
    , clears
    , dist
    , entry
    , gap
    , lean
    , lift
    , polarAt
    , sector
    , spin
    , sub
    )

{-| Where a follower comes to rest on the piece it rides. Everything works on
the outlines the solids are cut from.
-}

import Kit exposing (Point, polar, rotate)


sub : Point -> Point -> Point
sub ( ax, ay ) ( bx, by ) =
    ( ax - bx, ay - by )


dist : Point -> Point -> Float
dist a b =
    let
        ( x, y ) =
            sub a b
    in
    sqrt (x * x + y * y)


angleOf : Point -> Point -> Float
angleOf centre p =
    let
        ( x, y ) =
            sub p centre
    in
    atan2 y x


polarAt : Point -> Float -> Float -> Point
polarAt =
    polar


{-| A point turned about a centre.
-}
spin : Point -> Float -> Point -> Point
spin centre angle p =
    Kit.add centre (rotate angle (sub p centre))


edges : List Point -> List ( Point, Point )
edges outline =
    List.map2 Tuple.pair outline (List.drop 1 outline ++ List.take 1 outline)


{-| An annular sector, for the tests and for teeth.
-}
sector : Point -> { inner : Float, outer : Float, from : Float, to : Float } -> List Point
sector centre o =
    let
        arc r a b =
            List.map (\i -> polar centre r (a + (b - a) * toFloat i / 8)) (List.range 0 8)
    in
    arc o.outer o.from o.to ++ arc o.inner o.to o.from


{-| A point on a circle about `pivot` turns counter-clockwise from `start`
through at most `travel`. The first angle at which it meets one of the outlines,
or `travel` if it meets none.
-}
entry : { pivot : Point, radius : Float, start : Float, travel : Float } -> List (List Point) -> Float
entry path outlines =
    let
        ( px, py ) =
            path.pivot

        angle x y =
            let
                a =
                    atan2 y x - path.start

                wrapped =
                    a - 2 * pi * toFloat (floor ((a + 0.01) / (2 * pi)))
            in
            wrapped

        meet ( ( ax, ay ), ( bx, by ) ) best =
            let
                dx =
                    bx - ax

                dy =
                    by - ay

                fx =
                    ax - px

                fy =
                    ay - py

                a2 =
                    dx * dx + dy * dy

                b2 =
                    2 * (fx * dx + fy * dy)

                c2 =
                    fx * fx + fy * fy - path.radius * path.radius

                disc =
                    b2 * b2 - 4 * a2 * c2
            in
            if disc < 0 || a2 == 0 then
                best

            else
                let
                    take u found =
                        if u >= 0 && u <= 1 then
                            min found (max 0 (angle (fx + u * dx) (fy + u * dy)))

                        else
                            found

                    root =
                        sqrt disc
                in
                take ((-b2 - root) / (2 * a2)) (take ((-b2 + root) / (2 * a2)) best)
    in
    List.foldl (\outline best -> List.foldl meet best (edges outline)) path.travel outlines


segmentDistance : Point -> ( Point, Point ) -> Float
segmentDistance ( px, py ) ( ( ax, ay ), ( bx, by ) ) =
    let
        dx =
            bx - ax

        dy =
            by - ay

        l =
            dx * dx + dy * dy

        u =
            if l == 0 then
                0

            else
                clamp 0 1 (((px - ax) * dx + (py - ay) * dy) / l)
    in
    dist ( px, py ) ( ax + u * dx, ay + u * dy )


inside : Point -> List Point -> Bool
inside ( px, py ) outline =
    List.foldl
        (\( ( ax, ay ), ( bx, by ) ) odd ->
            if (ay > py) /= (by > py) && px < ax + (py - ay) / (by - ay) * (bx - ax) then
                not odd

            else
                odd
        )
        False
        (edges outline)


{-| A round pin of the given radius shares nothing with any outline.
-}
clears : Float -> List (List Point) -> Point -> Bool
clears radius outlines p =
    List.all
        (\outline ->
            not (inside p outline)
                && List.all (\e -> segmentDistance p e >= radius - 1.0e-6) (edges outline)
        )
        outlines


{-| The least turn, from 0 toward `limit`, at which a pin carried round `pivot`
stands clear of the outlines: how far a sprung follower is lifted.
-}
lift : { pivot : Point, pin : Point, radius : Float, limit : Float } -> List (List Point) -> Float
lift o outlines =
    let
        free a =
            clears o.radius outlines (spin o.pivot a o.pin)

        steps =
            24

        at i =
            o.limit * toFloat i / toFloat steps

        search i =
            if i > steps then
                o.limit

            else if free (at i) then
                refine (at (i - 1)) (at i) 14

            else
                search (i + 1)

        refine blocked clear n =
            if n == 0 then
                clear

            else
                let
                    middle =
                        (blocked + clear) / 2
                in
                if free middle then
                    refine blocked middle (n - 1)

                else
                    refine middle clear (n - 1)
    in
    if free 0 then
        0

    else
        search 1


{-| The direction of a straight leaf spring held at `anchor` that touches a
boss: `side` 1 passes it with the boss on the spring's left, -1 on its right.
`apart` is the boss radius and half the spring's thickness.
-}
lean : { anchor : Point, boss : Point, apart : Float, side : Float } -> Float
lean o =
    angleOf o.anchor o.boss - o.side * asin (o.apart / dist o.anchor o.boss)


{-| From a point to the nearest outline: negative inside one.
-}
gap : Point -> List (List Point) -> Float
gap p outlines =
    let
        distance outline =
            let
                nearest =
                    List.foldl (\e best -> min best (segmentDistance p e)) 1.0e9 (edges outline)
            in
            if inside p outline then
                -nearest

            else
                nearest
    in
    List.foldl (distance >> min) 1.0e9 outlines
