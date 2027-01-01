module Kit.Wheel exposing
    ( outline
    , rack
    , ratchet
    , snail
    , spoked
    , star
    , wheel
    , windows
    )

{-| Toothed things. Wheels and pinions take their numbers from `Layout`, so
teeth, module, place and resting phase always agree with their mates.
-}

import Cad.Solid exposing (Solid)
import Kit exposing (Point, polar)
import Layout exposing (Span)
import Watch.Cycloid as Cycloid


{-| The cycloidal outline of a wheel or pinion of `Layout`, in place and phased.
-}
outline : Layout.Wheel -> List Point
outline w =
    let
        mate =
            Layout.mate w |> Maybe.map .teeth |> Maybe.withDefault 10

        turn =
            Layout.phase w
    in
    Cycloid.cadOutline (Cycloid.full w.teeth) (Cycloid.full mate) (w.mod * toFloat w.teeth / 2)
        |> List.map (Kit.rotate turn >> Kit.add ( w.arbor.x, w.arbor.y ))


{-| A solid wheel or pinion with a bore.
-}
wheel : { bore : Float } -> Layout.Wheel -> Solid
wheel o w =
    Kit.prism w.z
        { outline = outline w
        , windows = []
        , holes = holes w o.bore
        }


holes : Layout.Wheel -> Float -> List ( Point, Float )
holes w bore =
    if bore > 0 then
        [ ( ( w.arbor.x, w.arbor.y ), bore ) ]

    else
        []


{-| A wheel crossed out: a hub, `spokes` arms of the given width and a rim as
wide as `rim` inside the pitch circle.
-}
spoked : { bore : Float, spokes : Int, hub : Float, arm : Float, rim : Float } -> Layout.Wheel -> Solid
spoked o w =
    Kit.prism w.z
        { outline = outline w
        , windows =
            windows ( w.arbor.x, w.arbor.y )
                { hub = o.hub, outer = w.mod * toFloat w.teeth / 2 - o.rim, spokes = o.spokes, arm = o.arm, turn = Layout.phase w }
        , holes = holes w o.bore
        }


{-| The openings between the spokes of a wheel, as polygons.
-}
windows : Point -> { hub : Float, outer : Float, spokes : Int, arm : Float, turn : Float } -> List (List Point)
windows centre o =
    let
        step =
            2 * pi / toFloat o.spokes

        arc r a b =
            List.map (\i -> polar centre r (a + (b - a) * toFloat i / 8)) (List.range 0 8)

        window i =
            let
                a =
                    o.turn + step * toFloat i

                outerEdge =
                    asin (o.arm / 2 / o.outer)

                innerEdge =
                    asin (o.arm / 2 / o.hub)
            in
            arc o.outer (a + outerEdge) (a + step - outerEdge) ++ arc o.hub (a + step - innerEdge) (a + innerEdge)
    in
    List.map window (List.range 0 (o.spokes - 1))


{-| A saw-toothed outline: each tooth rises along a slope and drops radially.
The first tip is at `turn`; the slopes climb counter-clockwise.
-}
ratchet : Point -> { teeth : Int, tip : Float, root : Float, turn : Float } -> List Point
ratchet centre o =
    let
        step =
            2 * pi / toFloat o.teeth
    in
    List.range 0 (o.teeth - 1)
        |> List.concatMap
            (\i ->
                let
                    a =
                        o.turn + step * toFloat i
                in
                [ polar centre o.tip a, polar centre o.root (a + 0.08 * step) ]
            )


{-| A star wheel with pointed teeth, the first at `turn`.
-}
star : Point -> { points : Int, tip : Float, root : Float, turn : Float } -> List Point
star centre o =
    let
        step =
            2 * pi / toFloat o.points
    in
    List.range 0 (o.points - 1)
        |> List.concatMap
            (\i ->
                let
                    a =
                        o.turn + step * toFloat i
                in
                [ polar centre o.tip a, polar centre o.root (a + step / 2) ]
            )


{-| A snail: equal sectors counter-clockwise from `turn`, one radius each, with
radial steps between.
-}
snail : Point -> { radii : List Float, turn : Float } -> List Point
snail centre o =
    let
        step =
            2 * pi / toFloat (List.length o.radii)
    in
    List.indexedMap
        (\i r ->
            List.map (\j -> polar centre r (o.turn + step * (toFloat i + toFloat j / 6))) (List.range 0 6)
        )
        o.radii
        |> List.concat


{-| A rack: a sector with `teeth` pointed teeth outward from the pitch radius,
the first centred at `from`, joined to its pivot by a boss of radius `hub`.
-}
rack : Point -> { radius : Float, mod : Float, teeth : Int, from : Float, hub : Float } -> List Point
rack centre o =
    let
        step =
            pi * o.mod / o.radius

        tooth i =
            let
                a =
                    o.from + step * toFloat i
            in
            [ polar centre (o.radius - 1.25 * o.mod) (a - 0.4 * step)
            , polar centre (o.radius + o.mod) (a - 0.15 * step)
            , polar centre (o.radius + o.mod) (a + 0.15 * step)
            , polar centre (o.radius - 1.25 * o.mod) (a + 0.4 * step)
            ]

        first =
            o.from - step

        last =
            o.from + step * toFloat o.teeth

        middle =
            (first + last) / 2

        hubArc =
            List.map (\i -> polar centre o.hub (middle + pi / 2 + pi * toFloat i / 8)) (List.range 0 8)
    in
    polar centre (o.radius - 1.25 * o.mod) first
        :: List.concatMap tooth (List.range 0 (o.teeth - 1))
        ++ polar centre (o.radius - 1.25 * o.mod) last
        :: hubArc
