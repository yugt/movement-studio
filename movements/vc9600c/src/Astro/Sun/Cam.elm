module Astro.Sun.Cam exposing (Follower, Track, contact, fingerAt, home, pressure, radii, reading, track, yearAngle, yearDays)

{-| The year wheel's closed grooves and the fingers that ride in them (CH719613B1).

A groove is cut so that a finger in it stands where the sun says on each day of one year. The motion is then
read back by solving the finger against the groove, not from the sun: what a display shows between and beyond
the design samples is what the metal would give.

-}

import Array exposing (Array)
import Gear exposing (Point)
import Layout
import Model


{-| The tropical train from one turn a day: 8 to 44, 10 to 89, 13 to 97.
-}
yearDays : Float
yearDays =
    44 * 89 * 97 / (8 * 10 * 13)


{-| The year wheel's turn since `Model.rest`, radians counter-clockwise.
-}
yearAngle : Float -> Float
yearAngle civil =
    2 * pi * (civil - Model.rest.civil) / yearDays


{-| One lever: its finger stands at `finger` when the display is in the middle of its yearly range. The display
(degrees clockwise) is `gain` times the lever's turn; `sense` is 1 when a growing reading turns the lever
counter-clockwise. `value` is what the display should read at a civil time.
-}
type alias Follower =
    { pivot : Point, finger : Point, gain : Float, sense : Float, value : Float -> Float }


{-| The pitch curve in the wheel's own frame: `table` is its radius at `size` equal steps of direction.
-}
type alias Track =
    { follower : Follower, middle : Float, table : Array Float, curve : Array Point }


size : Int
size =
    720


distance : Point -> Point -> Float
distance ( x, y ) ( u, v ) =
    sqrt ((u - x) ^ 2 + (v - y) ^ 2)


{-| The lever's direction with its finger at `finger`.
-}
home : Follower -> Float
home f =
    let
        ( px, py ) =
            f.pivot

        ( x, y ) =
            f.finger
    in
    atan2 (y - py) (x - px)


fingerAt : Follower -> Float -> Point
fingerAt f theta =
    Gear.pointAt f.pivot (distance f.pivot f.finger) theta


{-| Turn a point about the year wheel's axis.
-}
about : Float -> Point -> Point
about angle ( x, y ) =
    let
        ( cx, cy ) =
            Layout.sunAxis
    in
    ( cx + (x - cx) * cos angle - (y - cy) * sin angle
    , cy + (x - cx) * sin angle + (y - cy) * cos angle
    )


polar : Point -> ( Float, Float )
polar ( x, y ) =
    let
        ( cx, cy ) =
            Layout.sunAxis

        a =
            atan2 (y - cy) (x - cx)
    in
    ( if a < 0 then
        a + 2 * pi

      else
        a
    , distance ( x, y ) Layout.sunAxis
    )


track : Follower -> Track
track f =
    let
        start =
            Model.rest.civil

        -- What differs after a year is spread over the year, so that the groove closes.
        drift =
            f.value (start + yearDays) - f.value start

        values =
            List.map
                (\i ->
                    let
                        u =
                            toFloat i / toFloat size
                    in
                    f.value (start + u * yearDays) - drift * u
                )
                (List.range 0 (size - 1))

        middle =
            (Maybe.withDefault 0 (List.minimum values) + Maybe.withDefault 0 (List.maximum values)) / 2

        curve =
            List.indexedMap
                (\i v ->
                    fingerAt f (home f + f.sense * degrees (v - middle) / f.gain)
                        |> about (-2 * pi * toFloat i / toFloat size)
                )
                values

        sorted =
            List.sortBy Tuple.first (List.map polar curve)

        wrapped =
            List.map (\( a, r ) -> ( a - 2 * pi, r )) (List.drop (size - 2) sorted)
                ++ sorted
                ++ List.map (\( a, r ) -> ( a + 2 * pi, r )) (List.take 2 sorted)

        sample i points done =
            if i >= size then
                List.reverse done

            else
                let
                    a =
                        2 * pi * toFloat i / toFloat size
                in
                case points of
                    ( a0, r0 ) :: ((( a1, r1 ) :: _) as others) ->
                        if a1 < a then
                            sample i others done

                        else
                            sample (i + 1) points ((r0 + (r1 - r0) * (a - a0) / max 1.0e-9 (a1 - a0)) :: done)

                    _ ->
                        List.reverse done
    in
    { follower = f, middle = middle, table = Array.fromList (sample 0 wrapped []), curve = Array.fromList curve }


radiusAt : Track -> Float -> Float
radiusAt t direction =
    let
        u =
            direction / (2 * pi) * toFloat size

        i =
            floor u

        get k =
            Array.get (modBy size k) t.table |> Maybe.withDefault 0
    in
    get i + (get (i + 1) - get i) * (u - toFloat i)


{-| The lever's direction when its finger lies in the groove, the wheel having turned `angle`.
`error` moves the groove outwards, to plant a fault.
-}
contact : Float -> Track -> Float -> Float
contact error t angle =
    let
        f =
            t.follower

        gap theta =
            let
                ( a, r ) =
                    polar (fingerAt f theta)
            in
            r - radiusAt t (a - angle) - error

        halve n lo hi low =
            if n == 0 then
                (lo + hi) / 2

            else
                let
                    mid =
                        (lo + hi) / 2

                    m =
                        gap mid
                in
                if (m < 0) == (low < 0) then
                    halve (n - 1) mid hi m

                else
                    halve (n - 1) lo mid low

        from =
            home f - 0.3
    in
    halve 30 from (home f + 0.3) (gap from)


{-| What the display reads with the lever at `theta`.
-}
reading : Track -> Float -> Float
reading t theta =
    t.middle + (theta - home t.follower) * t.follower.gain * t.follower.sense * 180 / pi


{-| Smallest and largest radius of the pitch curve.
-}
radii : Track -> ( Float, Float )
radii t =
    let
        list =
            Array.toList t.table
    in
    ( Maybe.withDefault 0 (List.minimum list), Maybe.withDefault 0 (List.maximum list) )


{-| The largest pressure angle round the groove, in degrees: between the way the finger can move and the
groove's normal where it stands.
-}
pressure : Track -> Float
pressure t =
    let
        point i =
            Array.get (modBy size i) t.curve |> Maybe.withDefault ( 0, 0 )

        at i =
            let
                turn =
                    2 * pi * toFloat i / toFloat size

                ( ax, ay ) =
                    about turn (point (i - 1))

                ( bx, by ) =
                    about turn (point (i + 1))

                ( fx, fy ) =
                    about turn (point i)

                ( px, py ) =
                    t.follower.pivot

                ( nx, ny ) =
                    ( by - ay, ax - bx )

                ( mx, my ) =
                    ( py - fy, fx - px )

                cosine =
                    abs (nx * mx + ny * my) / (sqrt (nx * nx + ny * ny) * sqrt (mx * mx + my * my))
            in
            acos (min 1 cosine) * 180 / pi
    in
    List.foldl (\i worst -> max worst (at i)) 0 (List.range 0 (size - 1))
