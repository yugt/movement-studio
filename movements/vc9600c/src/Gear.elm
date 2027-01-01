module Gear exposing
    ( Point
    , arbor
    , bezier
    , bridge
    , centreDistance
    , circle
    , columnWheel
    , disc
    , insidePhase
    , jewel
    , lever
    , meshPhase
    , pinion
    , plate
    , pointAt
    , ratchet
    , ring
    , rounded
    , screw
    , snail
    , star
    , toothOutline
    , union
    , wheel
    )

{-| Solids for module authors. Millimetres and radians, angles counter-clockwise from +x.
`at` is the axis, `z` the back face, `height` goes towards +z. A `phase` is the direction of one tooth.
Every function returns one solid.
-}

import Cad.Machining exposing (screwMeridian)
import Cad.Solid exposing (Solid(..))
import Watch.Cycloid as Cycloid


type alias Point =
    ( Float, Float )


{-| The point at `radius` and `angle` from `centre`.
-}
pointAt : Point -> Float -> Float -> Point
pointAt ( x, y ) radius angle =
    ( x + radius * cos angle, y + radius * sin angle )


{-| `n` corners of a regular polygon of circumradius `radius`.
-}
circle : Point -> Float -> Int -> List Point
circle at radius n =
    List.map (\i -> pointAt at radius (2 * pi * toFloat i / toFloat n)) (List.range 0 (n - 1))


{-| Round disc or washer; `bore = 0` is solid.
-}
disc : { at : Point, z : Float, height : Float, radius : Float, bore : Float } -> Solid
disc d =
    Cylinder { x = Tuple.first d.at, y = Tuple.second d.at, zMin = d.z, height = d.height, radius = d.radius, bore = d.bore }


{-| One solid from pieces that overlap or share a face, e.g. a pinion on its arbor.
-}
union : List Solid -> Solid
union items =
    Cut (Fuse items) []


{-| A prism with straight edges, polygon holes and exactly round bores.
-}
plate : { outline : List Point, holes : List (List Point), bores : List ( Point, Float ), z : Float, height : Float } -> Solid
plate p =
    Profile
        { loops = List.map (distinct >> List.map List.singleton) (p.outline :: p.holes)
        , bores = List.filter (\( _, r ) -> r > 0) p.bores
        , zMin = p.z
        , height = p.height
        , bevel = 0
        }


{-| Drops corners closer than 0.1 µm to their neighbour: an edge of no length breaks the solid.
-}
distinct : List Point -> List Point
distinct points =
    let
        near ( x, y ) ( u, v ) =
            abs (x - u) < 1.0e-4 && abs (y - v) < 1.0e-4

        add p kept =
            case kept of
                q :: _ ->
                    if near p q then
                        kept

                    else
                        p :: kept

                [] ->
                    [ p ]
    in
    case List.reverse (List.foldl add [] points) of
        first :: rest ->
            case List.reverse rest of
                last :: others ->
                    if near first last then
                        first :: List.reverse others

                    else
                        first :: rest

                [] ->
                    [ first ]

        [] ->
            []



-- Teeth


{-| Watch teeth with radial flanks and rounded heads, loose enough to mesh at `centreDistance`.
Wheels over 16 teeth have a full head; pinions are thinner and lower.
-}
toothOutline : { teeth : Int, module_ : Float, phase : Float } -> Point -> List Point
toothOutline g at =
    let
        r =
            toFloat g.teeth / 2

        ( thick, head ) =
            if g.teeth > 16 then
                ( 0.44 * pi, 0.95 )

            else
                ( 0.38 * pi, 0.65 )
    in
    toothed { teeth = g.teeth, module_ = g.module_, phase = g.phase, tip = r + head, root = r - 1.35, thick = thick } at


toothed : { teeth : Int, module_ : Float, phase : Float, tip : Float, root : Float, thick : Float } -> Point -> List Point
toothed g at =
    let
        r =
            toFloat g.teeth / 2

        half =
            g.thick / 2 / r

        polar =
            pointAt ( 0, 0 )

        flankThenSpace =
            [ polar r half, polar g.root half, polar g.root (pi / toFloat g.teeth) ]

        section =
            Cycloid.tooth ([ ( g.tip, 0 ), polar (r + 0.6 * (g.tip - r)) (0.78 * half) ] ++ flankThenSpace)
    in
    Cycloid.outline g.teeth (r * g.module_) section
        |> List.map (turnedTo g.phase at)


turnedTo : Float -> Point -> Point -> Point
turnedTo a ( cx, cy ) ( x, y ) =
    ( cx + x * cos a - y * sin a, cy + x * sin a + y * cos a )


{-| Distance between the axes of two meshing wheels (external).
-}
centreDistance : Float -> Int -> Int -> Float
centreDistance module_ a b =
    module_ * toFloat (a + b) / 2


{-| Phase of the second wheel so that its teeth sit in the gaps of the first.
-}
meshPhase : { at : Point, teeth : Int, phase : Float } -> { at : Point, teeth : Int } -> Float
meshPhase a b =
    let
        line =
            direction a.at b.at

        u =
            (line - a.phase) * toFloat a.teeth / (2 * pi)
    in
    line + pi - (0.5 - u) * 2 * pi / toFloat b.teeth


{-| Phase of a pinion running inside a ring (`ring` first, pinion second).
-}
insidePhase : { at : Point, teeth : Int, phase : Float } -> { at : Point, teeth : Int } -> Float
insidePhase outer inner =
    let
        line =
            direction outer.at inner.at

        u =
            (line - outer.phase) * toFloat outer.teeth / (2 * pi)
    in
    line - (u - 0.5) * 2 * pi / toFloat inner.teeth


direction : Point -> Point -> Float
direction ( x, y ) ( u, v ) =
    atan2 (v - y) (u - x)


{-| Spur wheel. `arms = 0` is a solid web; arms are left out when the wheel is too small for them.
Outside radius is `module_ * (teeth / 2 + 0.95)`.
-}
wheel : { at : Point, z : Float, height : Float, teeth : Int, module_ : Float, phase : Float, bore : Float, arms : Int } -> Solid
wheel w =
    let
        pitch =
            toFloat w.teeth * w.module_ / 2

        rim =
            pitch - 1.35 * w.module_ - max (1.2 * w.module_) (0.09 * pitch)

        hub =
            max (w.bore * 2) (0.2 * pitch)

        width =
            max 0.16 (0.1 * pitch)

        window i =
            let
                step =
                    2 * pi / toFloat w.arms

                from =
                    w.phase + step * toFloat i

                arc r reverse =
                    let
                        inset =
                            asin (min 0.9 (width / 2 / r))

                        ( a, b ) =
                            ( from + inset, from + step - inset )
                    in
                    List.map
                        (\k ->
                            pointAt w.at
                                r
                                (if reverse then
                                    b + (a - b) * toFloat k / 8

                                 else
                                    a + (b - a) * toFloat k / 8
                                )
                        )
                        (List.range 0 8)
            in
            arc hub False ++ arc rim True

        windows =
            if w.arms > 0 && rim - hub > 0.25 && 2 * pi * hub / toFloat w.arms > 1.3 * width then
                List.map window (List.range 0 (w.arms - 1))

            else
                []
    in
    plate
        { outline = toothOutline { teeth = w.teeth, module_ = w.module_, phase = w.phase } w.at
        , holes = windows
        , bores = [ ( w.at, w.bore ) ]
        , z = w.z
        , height = w.height
        }


{-| A pinion (few leaves). `union` it with an `arbor` to make one part, with `bore = 0`.
-}
pinion : { at : Point, z : Float, height : Float, leaves : Int, module_ : Float, phase : Float, bore : Float } -> Solid
pinion p =
    plate
        { outline = toothOutline { teeth = p.leaves, module_ = p.module_, phase = p.phase } p.at
        , holes = []
        , bores = [ ( p.at, p.bore ) ]
        , z = p.z
        , height = p.height
        }


{-| Ring with internal teeth; `outer` is its outside radius.
-}
ring : { at : Point, z : Float, height : Float, teeth : Int, module_ : Float, phase : Float, outer : Float } -> Solid
ring g =
    let
        r =
            toFloat g.teeth / 2

        inner =
            toothed { teeth = g.teeth, module_ = g.module_, phase = g.phase, tip = r - 0.65, root = r + 1.35, thick = 0.4 * pi } g.at
    in
    Profile
        { loops = [ round g.at g.outer, List.map List.singleton inner ]
        , bores = []
        , zMin = g.z
        , height = g.height
        , bevel = 0
        }



-- Four cubic Bezier quarters, within 0.03 % of a circle.


round : Point -> Float -> List (List Point)
round at r =
    let
        k =
            0.5523 * r

        quarter i =
            let
                a =
                    pi / 2 * toFloat i
            in
            [ pointAt at r a
            , pointAt (pointAt at r a) k (a + pi / 2)
            , pointAt (pointAt at r (a + pi / 2)) k a
            ]
    in
    List.map quarter (List.range 0 3)


{-| Star wheel with straight-sided points, for jumpers. The first tip points along `phase`.
-}
star : { at : Point, z : Float, height : Float, points : Int, tip : Float, root : Float, phase : Float, bore : Float } -> Solid
star s =
    let
        corner i =
            pointAt s.at
                (if modBy 2 i == 0 then
                    s.tip

                 else
                    s.root
                )
                (s.phase + pi * toFloat i / toFloat s.points)
    in
    plate { outline = List.map corner (List.range 0 (2 * s.points - 1)), holes = [], bores = [ ( s.at, s.bore ) ], z = s.z, height = s.height }


{-| Saw-toothed wheel for clicks and column wheels: each tooth rises to `tip` counter-clockwise, then drops radially.
-}
ratchet : { at : Point, z : Float, height : Float, teeth : Int, tip : Float, root : Float, phase : Float, bore : Float } -> Solid
ratchet s =
    let
        step =
            2 * pi / toFloat s.teeth

        tooth i =
            let
                a =
                    s.phase + step * toFloat i
            in
            [ pointAt s.at s.root a, pointAt s.at s.tip (a + 0.82 * step), pointAt s.at s.tip (a + 0.9 * step) ]
    in
    plate { outline = List.concatMap tooth (List.range 0 (s.teeth - 1)), holes = [], bores = [ ( s.at, s.bore ) ], z = s.z, height = s.height }


{-| Column wheel: a ratchet of `teeth` under `columns` pillars between radii `inner` and `outer`.
`z` is the back of the ratchet, which is `base` thick; the pillars rise `height` above it.
`phase` is the middle of the first pillar.
-}
columnWheel : { at : Point, z : Float, base : Float, height : Float, columns : Int, teeth : Int, outer : Float, inner : Float, phase : Float, bore : Float } -> Solid
columnWheel c =
    let
        step =
            2 * pi / toFloat c.columns

        pillar i =
            let
                mid =
                    c.phase + step * toFloat i

                arc r from to =
                    List.map (\k -> pointAt c.at r (mid + step * (from + (to - from) * toFloat k / 4))) (List.range 0 4)
            in
            Prism
                { outline = arc c.outer -0.24 0.24 ++ arc c.inner 0.2 -0.2
                , holes = []
                , zMin = c.z + c.base - 0.02
                , height = c.height + 0.02
                }
    in
    union
        (ratchet { at = c.at, z = c.z, height = c.base, teeth = c.teeth, tip = c.outer * 1.18, root = c.outer * 1.02, phase = c.phase, bore = c.bore }
            :: List.map pillar (List.range 0 (c.columns - 1))
        )


{-| A cam or snail from its radius as a function of angle (0 to 2 pi). Each of the `sectors` is sampled inside
its own ends, so a function that jumps between sectors gives exact radial steps. Use `sectors = 1` for a smooth cam.
-}
snail : { at : Point, z : Float, height : Float, radius : Float -> Float, sectors : Int, bore : Float } -> Solid
snail s =
    let
        span =
            2 * pi / toFloat s.sectors

        per =
            max 2 (96 // s.sectors)

        sector i =
            List.map
                (\k ->
                    let
                        a =
                            span * (toFloat i + toFloat k / toFloat per)

                        inside =
                            span * (toFloat i + clamp 0.001 0.999 (toFloat k / toFloat per))
                    in
                    pointAt s.at (s.radius inside) a
                )
                (List.range 0 per)
    in
    plate { outline = List.concatMap sector (List.range 0 (s.sectors - 1)), holes = [], bores = [ ( s.at, s.bore ) ], z = s.z, height = s.height }



-- Arbors, screws, jewels


{-| Turned arbor built from `z` upwards as (length, radius) steps.
-}
arbor : Point -> Float -> List ( Float, Float ) -> Solid
arbor ( x, y ) z steps =
    let
        add ( length, r ) ( top, points ) =
            ( top + length, points ++ [ ( r, top ), ( r, top + length ) ] )

        ( end, sides ) =
            List.foldl add ( 0, [] ) steps
    in
    Revolve { x = x, y = y, z = z, profile = ( 0, 0 ) :: sides ++ [ ( 0, end ) ] }


{-| Slotted screw. `z` is the face the head sits on; `side = 1` for a head towards +z (front), -1 towards the back.
The head is 0.6 of `head` high; the shank of radius `shank` runs `length` into the plate.
-}
screw : { at : Point, z : Float, side : Int, head : Float, shank : Float, length : Float, slot : Float } -> Solid
screw s =
    let
        high =
            0.6 * s.head

        meridian =
            ( 0, -s.length )
                :: ( s.shank, -s.length )
                :: ( s.shank, 0 )
                :: List.drop 1 (screwMeridian { zClamp = 0, zTop = high, rHead = s.head, chamfer = 0.25 * s.head })

        profile =
            if s.side < 0 then
                List.reverse (List.map (\( r, h ) -> ( r, -h )) meridian)

            else
                meridian

        sign =
            if s.side < 0 then
                -1

            else
                1

        width =
            0.18 * s.head

        depth =
            0.5 * high

        ( x, y ) =
            s.at

        across =
            List.map (turnedTo s.slot s.at)
                [ ( -1.2 * s.head, -width ), ( 1.2 * s.head, -width ), ( 1.2 * s.head, width ), ( -1.2 * s.head, width ) ]
    in
    Cut (Revolve { x = x, y = y, z = s.z, profile = profile })
        [ Prism { outline = across, holes = [], zMin = s.z + sign * (high - depth / 2) - depth / 2 - 0.005, height = depth + 0.01 } ]


{-| Bored jewel with an oil sink on its `side` (1 front, -1 back). `z` is its back face.
-}
jewel : { at : Point, z : Float, height : Float, radius : Float, bore : Float, side : Int } -> Solid
jewel j =
    let
        sink =
            0.35 * j.height

        mouth =
            j.bore + 0.5 * (j.radius - j.bore)

        front =
            [ ( j.bore, 0 ), ( j.radius, 0 ), ( j.radius, j.height ), ( mouth, j.height ), ( j.bore, j.height - sink ) ]

        ( x, y ) =
            j.at
    in
    Revolve
        { x = x
        , y = y
        , z = j.z
        , profile =
            if j.side < 0 then
                List.reverse (List.map (\( r, h ) -> ( r, j.height - h )) front)

            else
                front
        }



-- Bridges and levers


{-| Cubic Bezier as `n` + 1 points, for smooth outlines and centre lines.
-}
bezier : Int -> Point -> Point -> Point -> Point -> List Point
bezier n ( ax, ay ) ( bx, by ) ( cx, cy ) ( dx, dy ) =
    let
        at i =
            let
                t =
                    toFloat i / toFloat n

                u =
                    1 - t

                mix a b c d =
                    u * u * u * a + 3 * u * u * t * b + 3 * u * t * t * c + t * t * t * d
            in
            ( mix ax bx cx dx, mix ay by cy dy )
    in
    List.map at (List.range 0 n)


{-| A polygon with its corners rounded, as Bezier segments. Each rounding takes at most half of an edge.
-}
rounded : Float -> List Point -> List (List Point)
rounded radius points =
    let
        before =
            List.drop (List.length points - 1) points ++ points

        after =
            List.drop 1 points ++ List.take 1 points

        toward ( x, y ) ( u, v ) =
            let
                length =
                    sqrt ((u - x) ^ 2 + (v - y) ^ 2)

                t =
                    if length > 0 then
                        min 0.45 (radius / length)

                    else
                        0
            in
            ( x + (u - x) * t, y + (v - y) * t )

        corner p q n =
            if radius <= 0 then
                [ [ q ] ]

            else
                [ [ toward q p, q ], [ toward q n ] ]
    in
    List.concat (List.map3 corner before points after)


{-| Bridge, cock or plate: a polygon with corners rounded to `corner`, both faces chamfered by `bevel`
(Anglage; 0 for none) and round bores. Keep `bevel` under a third of the height and of the narrowest web.
-}
bridge : { outline : List Point, corner : Float, bevel : Float, bores : List ( Point, Float ), z : Float, height : Float } -> Solid
bridge b =
    Profile { loops = [ rounded b.corner b.outline ], bores = b.bores, zMin = b.z, height = b.height, bevel = b.bevel }


{-| Flat lever or spring along a centre line; each point carries the width there. Ends are rounded.
Bends must be gentle compared with the width.
-}
lever : { path : List ( Point, Float ), bores : List ( Point, Float ), z : Float, height : Float } -> Solid
lever l =
    let
        points =
            List.map Tuple.first l.path

        ahead =
            List.map2 direction points (List.drop 1 points)

        into =
            List.take 1 ahead ++ ahead

        out =
            ahead ++ List.drop (List.length ahead - 1) ahead

        side sign =
            List.map3
                (\( p, w ) a b ->
                    let
                        turn =
                            atan2 (sin (b - a)) (cos (b - a))
                    in
                    pointAt p (w / 2 / max 0.5 (cos (turn / 2))) (a + turn / 2 + sign * pi / 2)
                )
                l.path
                into
                out

        cap ( p, w ) from =
            List.map (\k -> pointAt p (w / 2) (from - pi * toFloat k / 6)) (List.range 1 5)

        end pick list =
            List.head (pick list) |> Maybe.withDefault ( ( 0, 0 ), 0 )

        first list =
            List.head list |> Maybe.withDefault 0
    in
    plate
        { outline =
            side 1
                ++ cap (end List.reverse l.path) (first (List.reverse out) + pi / 2)
                ++ List.reverse (side -1)
                ++ cap (end identity l.path) (first into - pi / 2)
        , holes = []
        , bores = l.bores
        , z = l.z
        , height = l.height
        }
