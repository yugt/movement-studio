module DateRepeater.Reading exposing
    ( Feeler
    , blows
    , digits
    , fall
    , outline
    , read
    , snailTurn
    , tens
    , tip
    , units
    )

{-| The tens and units snails and what their feelers find.

Both snails have a sector for each day of a month of 31 and turn with the date
star. A sector's depth is its day's tens or units digit in steps. The faces
between sectors are cut along the path of the feeler's pin, so that the pin
meets the depth of its day. What is sounded is read from how far each feeler
falls before its pin meets the outline, never from the date.

-}

import Calendar.Motion
import Kit exposing (Point, polar)
import State exposing (State)
import Strike.Follow as Follow
import Strike.Plan as Plan exposing (Blow, Hammer(..))


type alias Feeler =
    { snail : Point
    , pivot : Point
    , arm : Float -- pivot to pin
    , home : Float -- bearing of the pin from the pivot at the shallowest step
    , step : Float -- swing for one step
    , levels : Int
    }


{-| The radius of the pin on the shallowest step, and the pin's own.
-}
outer : Float
outer =
    2.2


pinRadius : Float
pinRadius =
    0.07


snailAt : Point
snailAt =
    ( 6.3, -8.7 )


{-| A feeler whose pin starts at `bearing` from the snail and falls straight
inward, `depth` a step.
-}
feeler : { bearing : Float, depth : Float, levels : Int } -> Feeler
feeler o =
    let
        arm =
            3.5

        start =
            polar snailAt (outer + pinRadius) o.bearing

        pivot =
            Kit.add start ( arm * sin o.bearing, -arm * cos o.bearing )
    in
    { snail = snailAt
    , pivot = pivot
    , arm = arm
    , home = Follow.angleOf pivot start
    , step = o.depth / arm
    , levels = o.levels
    }


tens : Feeler
tens =
    feeler { bearing = degrees 90, depth = 0.35, levels = 4 }


units : Feeler
units =
    feeler { bearing = 0, depth = 0.13, levels = 10 }


tip : Feeler -> Float -> Point
tip f swing =
    polar f.pivot f.arm (f.home + swing)


{-| Tens and units of a day of the month.
-}
digits : Int -> ( Int, Int )
digits day =
    ( day // 10, modBy 10 day )


{-| The snail cut for `digit` of each day, as it stands on the first.
-}
outline : Feeler -> (Int -> Int) -> List Point
outline f digit =
    let
        half =
            pi / 31

        level day =
            f.step * toFloat (digit day)

        turned a =
            Follow.spin f.snail a

        -- The snail turns counter-clockwise, so each day's sector lies
        -- clockwise of the one before: sector k, counted counter-clockwise, is
        -- that of the day 31 - k days on from the first.
        sector k =
            let
                a =
                    2 * pi * toFloat k / 31

                here =
                    level (modBy 31 (31 - k) + 1)

                next =
                    level (modBy 31 (30 - k) + 1)

                on =
                    tip f here

                radius =
                    Follow.dist f.snail on - pinRadius

                bearing =
                    Follow.angleOf f.snail on

                face i =
                    let
                        q =
                            tip f (here + (next - here) * toFloat i / 6)
                    in
                    turned (a + half) (polar f.snail (Follow.dist f.snail q - pinRadius) (Follow.angleOf f.snail q))
            in
            -- The next point starts the face, or the next sector where the
            -- depth does not change, so neither is given twice.
            List.map (\i -> polar f.snail radius (bearing + a - half + 2 * half * toFloat i / 4)) (List.range 0 3)
                ++ (if next == here then
                        []

                    else
                        List.map face (List.range 0 5)
                   )
    in
    List.concatMap sector (List.range 0 30)


{-| How far the feeler falls before its pin meets the snail `shape`, turned by
`turn`.
-}
fall : Feeler -> List Point -> Float -> Float
fall f shape turn =
    let
        placed =
            [ List.map (Follow.spin f.snail turn) shape ]

        free s =
            Follow.clears (pinRadius - 0.004) placed (tip f s)

        deepest =
            f.step * toFloat (f.levels - 1)

        coarse =
            f.step / 4

        seek s =
            if s >= deepest + f.step then
                s

            else if free (s + coarse) then
                seek (s + coarse)

            else
                refine s (s + coarse) 10

        refine clear met n =
            if n == 0 then
                clear

            else if free ((clear + met) / 2) then
                refine ((clear + met) / 2) met (n - 1)

            else
                refine clear ((clear + met) / 2) (n - 1)
    in
    seek 0


{-| The steps each feeler finds with the date star turned by `turn`.
-}
read : Float -> ( Int, Int )
read turn =
    ( round (fall tens tensOutline turn / tens.step)
    , round (fall units unitsOutline turn / units.step)
    )


tensOutline : List Point
tensOutline =
    outline tens (digits >> Tuple.first)


unitsOutline : List Point
unitsOutline =
    outline units (digits >> Tuple.second)


{-| High then low for each ten, then a high blow for each unit.
-}
blows : State -> List Blow
blows state =
    let
        ( t, u ) =
            read (snailTurn state)
    in
    Plan.blowTimes (List.concat (List.repeat t [ High, Low ]) ++ List.repeat u High)


{-| The snails turn with the date star, through two meshes.
-}
snailTurn : State -> Float
snailTurn state =
    2 * pi * ((Calendar.Motion.motion state).date - 1) / 31
