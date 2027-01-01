module Calendar.Plan exposing
    ( Point
    , add
    , at
    , bar
    , dir
    , disc
    , follow
    , followAll
    , gap
    , gear
    , gearPoints
    , level
    , mesh
    , meshingCircle
    , near
    , plane
    , polar
    , pose
    , prism
    , ring
    , rotateAbout
    , samples
    , star
    , sub
    , turn
    , wire
    )

{-| The calendar module's own drawing board. Everything here is laid out as
seen from the calendar side, `(u, v)` with u to the right and angles
counter-clockwise; `at` and `turn` mirror it into the model once.

Below the module's plate the height is cut into eleven levels, so that parts on
different levels cannot touch.

-}

import Cad.Solid exposing (Solid)
import Kit
import Kit.Lever
import Layout exposing (Span)
import Pose exposing (Pose)
import Watch.Cycloid as Cycloid


type alias Point =
    ( Float, Float )


{-| Level 1 is nearest the calendar face.
-}
level : Int -> Span
level n =
    let
        low =
            0.92 + 0.17 * toFloat (n - 1)
    in
    case n of
        -- the moon's disc and the run of its corrector, on the time side
        50 ->
            Span 10.31 10.47

        51 ->
            Span 9.48 9.68

        _ ->
            Span low (low + 0.15)


{-| From the bottom of one level to the top of another.
-}
plane : Int -> Int -> Span
plane from to =
    Span (level from).low (level to).high


gap : Float
gap =
    0.02


add : Point -> Point -> Point
add ( a, b ) ( c, d ) =
    ( a + c, b + d )


sub : Point -> Point -> Point
sub ( a, b ) ( c, d ) =
    ( a - c, b - d )


polar : Point -> Float -> Float -> Point
polar =
    Kit.polar


dir : Point -> Point -> Float
dir ( ax, ay ) ( bx, by ) =
    atan2 (by - ay) (bx - ax)


near : Point -> Point -> Float
near ( ax, ay ) ( bx, by ) =
    sqrt ((bx - ax) ^ 2 + (by - ay) ^ 2)


rotateAbout : Point -> Float -> Point -> Point
rotateAbout c a p =
    add c (Kit.rotate a (sub p c))


{-| A point of the board in the model.
-}
at : Point -> Point
at ( u, v ) =
    ( -u, v )


{-| A turn about a point of the board, counter-clockwise on the board.
-}
turn : Point -> Float -> Pose
turn c a =
    Pose.turn (at c) -a


{-| The motion that takes a part drawn with its pivot at `from` and heading 0
to pivot `to`, turned by `a` on the board.
-}
pose : { from : Point, to : Point, angle : Float } -> Pose
pose o =
    turn o.from o.angle
        |> Pose.andThen (Pose.move (Tuple.first o.from - Tuple.first o.to) (Tuple.second o.to - Tuple.second o.from) 0)


{-| A flat outline with holes, given on the board.
-}
prism : Span -> List Point -> List ( Point, Float ) -> Solid
prism z outline holes =
    Kit.prism z
        { outline = List.reverse (List.map at outline)
        , windows = []
        , holes = List.map (\( p, r ) -> ( at p, r )) holes
        }


disc : Point -> Span -> Float -> Solid
disc c z r =
    Kit.disc (at c) z r


ring : Point -> Span -> Float -> Float -> Solid
ring c z outer inner =
    Kit.tube (at c) z outer inner


{-| A lever drawn along its centre line, with bosses and holes.
-}
bar : Span -> { path : List ( Point, Float ), bosses : List ( Point, Float ), holes : List ( Point, Float ) } -> Solid
bar z o =
    let
        flip =
            List.map (\( p, r ) -> ( at p, r ))
    in
    Kit.Lever.lever z { path = flip o.path, bosses = flip o.bosses, holes = flip o.holes }


wire : Float -> List Point -> Solid
wire z points =
    Kit.Lever.wire { z = z, radius = 0.055 } (List.map at points)


{-| A pointed star on the board, first tip at `phase`.
-}
star : Point -> { teeth : Int, tip : Float, root : Float, phase : Float } -> List Point
star c o =
    let
        step =
            2 * pi / toFloat o.teeth
    in
    List.range 0 (o.teeth - 1)
        |> List.concatMap
            (\i ->
                [ polar c o.tip (o.phase + step * toFloat i)
                , polar c o.root (o.phase + step * (toFloat i + 0.5))
                ]
            )


{-| A cycloidal wheel in the model: centre on the board, teeth, mate's teeth,
module and resting turn in the model.
-}
gear : { at : Point, teeth : Int, mate : Int, mod : Float, phase : Float, z : Span, holes : List Float } -> Solid
gear o =
    let
        c =
            at o.at
    in
    Kit.prism o.z
        { outline =
            Cycloid.cadOutline (Cycloid.full o.teeth) (Cycloid.full o.mate) (o.mod * toFloat o.teeth / 2)
                |> List.map (Kit.rotate o.phase >> Kit.add c)
        , windows = []
        , holes = List.map (Tuple.pair c) o.holes
        }


{-| That wheel's outline on the board.
-}
gearPoints : { at : Point, teeth : Int, mate : Int, mod : Float, phase : Float } -> List Point
gearPoints o =
    Cycloid.cadOutline (Cycloid.full o.teeth) (Cycloid.full o.mate) (o.mod * toFloat o.teeth / 2)
        |> List.map (Kit.rotate o.phase >> Kit.add (at o.at) >> at)


{-| The resting turn (in the model) of a wheel at `to` driven from `from`.
-}
mesh : { from : Point, to : Point, phase : Float, driver : Int, driven : Int } -> Float
mesh o =
    Cycloid.meshPhase
        { line = dir (at o.from) (at o.to)
        , phase = o.phase
        , n = o.driver
        , m = o.driven
        }


{-| Where a wheel must sit to mesh with two others: at distance `ra` from `a`
and `rb` from `b`, on the side `side` (1 left of a to b, -1 right).
-}
meshingCircle : Float -> Point -> Float -> Point -> Float -> Point
meshingCircle side a ra b rb =
    let
        d =
            near a b

        x =
            (ra * ra - rb * rb + d * d) / (2 * d)

        h =
            sqrt (max 0 (ra * ra - x * x))
    in
    polar (polar a x (dir a b)) h (dir a b + side * pi / 2)


{-| Points along a closed outline, no further apart than a follower can tell.
-}
samples : List Point -> List Point
samples outline =
    case outline of
        [] ->
            []

        first :: rest ->
            List.map2
                (\( ax, ay ) ( bx, by ) ->
                    let
                        n =
                            max 1 (ceiling (near ( ax, ay ) ( bx, by ) / 0.07))
                    in
                    List.map
                        (\i ->
                            let
                                t =
                                    toFloat i / toFloat n
                            in
                            ( ax + (bx - ax) * t, ay + (by - ay) * t )
                        )
                        (List.range 0 (n - 1))
                )
                outline
                (rest ++ [ first ])
                |> List.concat


{-| A sprung follower: a round nose of radius `nose`, `arm` from its pivot,
turns from heading `from` in the sense `sense` until it first touches one of
the points. This is the heading it stops at.
-}
follow : { pivot : Point, arm : Float, nose : Float, from : Float, sense : Float } -> List Point -> Float
follow o =
    followAll { pivot = o.pivot, rounds = [ { arm = o.arm, off = 0, radius = o.nose } ], from = o.from, sense = o.sense }


{-| The same for a follower made of several rounds, each `arm` from the pivot
and `off` from the heading: a nose and the stem behind it.
-}
followAll : { pivot : Point, rounds : List { arm : Float, off : Float, radius : Float }, from : Float, sense : Float } -> List Point -> Float
followAll o points =
    let
        around a =
            let
                t =
                    a / (2 * pi)
            in
            2 * pi * (t - toFloat (floor t))

        entry round ( qx, qy ) best =
            let
                dx =
                    qx - Tuple.first o.pivot

                dy =
                    qy - Tuple.second o.pivot

                d =
                    sqrt (dx * dx + dy * dy)
            in
            if d > round.arm + round.radius + 0.01 || d < abs (round.arm - round.radius) then
                best

            else
                let
                    -- a little wider than the round, for the outlines' samples
                    half =
                        acos (clamp -1 1 ((round.arm * round.arm + d * d - (round.radius + 0.01) ^ 2) / (2 * round.arm * d)))

                    way =
                        around (o.sense * (atan2 dy dx - o.sense * half - o.from - round.off))
                in
                -- already inside: stay
                if way > 2 * pi - 2 * half then
                    0

                else
                    min best way

        travel =
            List.foldl (\round best -> List.foldl (entry round) best points) 7 o.rounds
    in
    o.from
        + o.sense
        * (if travel > 6.9 then
            0

           else
            travel
          )
