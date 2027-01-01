module Kit.Lever exposing (bar, lever, wire)

{-| Levers, jumpers and springs drawn along their centre lines.
-}

import Cad.Solid exposing (Solid(..))
import Kit exposing (Point, polar)
import Layout exposing (Span)


{-| The outline of a strip along a centre line, given as points with half
widths, with round ends. Keep the half widths smaller than the bends.
-}
bar : List ( Point, Float ) -> List Point
bar path =
    let
        direction ( ( ax, ay ), _ ) ( ( bx, by ), _ ) =
            atan2 (by - ay) (bx - ax)

        headings =
            List.map2 direction path (List.drop 1 path)

        -- At a corner, the mean heading, and the width stretched to the mitre.
        side sign i ( p, w ) =
            let
                before =
                    at (max 0 (i - 1))

                after =
                    at (min (List.length headings - 1) i)

                at n =
                    List.drop n headings |> List.head |> Maybe.withDefault 0

                half =
                    atan2 (sin (after - before)) (cos (after - before)) / 2
            in
            polar p (w / cos half) (before + half + sign * pi / 2)

        -- Half a circle counter-clockwise, less its ends, which the sides give.
        cap ( p, w ) from =
            List.map (\i -> polar p w (from + pi * toFloat i / 8)) (List.range 1 7)

        ends list =
            ( List.head list, List.head (List.reverse list) )
    in
    case ( ends path, ends headings ) of
        ( ( Just first, Just last ), ( Just start, Just finish ) ) ->
            List.indexedMap (side -1) path
                ++ cap last (finish - pi / 2)
                ++ List.reverse (List.indexedMap (side 1) path)
                ++ cap first (start + pi / 2)

        _ ->
            []


{-| A flat lever or leaf spring: the strip along `path`, round bosses, and
holes.
-}
lever : Span -> { path : List ( Point, Float ), bosses : List ( Point, Float ), holes : List ( Point, Float ) } -> Solid
lever z o =
    let
        strip =
            Kit.prism z { outline = bar o.path, windows = [], holes = [] }

        body =
            Kit.union (strip :: List.map (\( p, r ) -> Kit.disc p z r) o.bosses)
    in
    if List.isEmpty o.holes then
        body

    else
        Cut body (Kit.drill z o.holes)


{-| A round wire in a plane, smooth through the points: a wire spring or a gong.
-}
wire : { z : Float, radius : Float } -> List Point -> Solid
wire o points =
    let
        padded =
            List.take 1 points ++ points ++ List.take 1 (List.reverse points)

        segment ( ax, ay ) ( bx, by ) ( cx, cy ) ( dx, dy ) =
            [ ( bx, by, o.z )
            , ( bx + (cx - ax) / 6, by + (cy - ay) / 6, o.z )
            , ( cx - (dx - bx) / 6, cy - (dy - by) / 6, o.z )
            , ( cx, cy, o.z )
            ]

        segments list =
            case list of
                a :: b :: c :: d :: rest ->
                    segment a b c d :: segments (b :: c :: d :: rest)

                _ ->
                    []
    in
    Wire { segments = segments padded, radius = o.radius }
