module Astro.Calendar.Program exposing (Mech, camLength, camRadius, corrections, cycle, date, digit, month, programme, step, weekPosition, weekday, year)

{-| The perpetual calendar as a mechanism (all inferred: no patent or picture of it is published).

The 48-month programme cam has one sector a month, cut to the month's length in a four-year cycle. Each night the
grand lever feels the sector under its nose; when the date star has reached that length, the lever's click carries it
on to 1, and the date star's finger moves the month star and with it the cam. Nothing here asks the calendar.

A 48-month cam knows no century rule: it gives 29 February in 2100. The owner then advances the date by one with its
corrector, on 2100-03-01, 2200-03-01 and 2300-03-01 (`corrections`), and the model shows the corrected watch.

-}

import Array exposing (Array)
import Sky.Calendar as Calendar


{-| `date` is 1 to 31, `programme` the month in the four-year cycle, 0 for January of a leap year.
-}
type alias Mech =
    { date : Int, programme : Int }


{-| How the cam is cut: the length of each of its 48 months.
-}
camLength : Int -> Int
camLength p =
    case modBy 12 p of
        1 ->
            if p < 12 then
                29

            else
                28

        3 ->
            30

        5 ->
            30

        8 ->
            30

        10 ->
            30

        _ ->
            31


{-| Radius of the cam sector: 0.2 mm a day, the highest for 31 days.
-}
camRadius : Int -> Float
camRadius p =
    1.4 + 0.2 * toFloat (camLength p - 28)


{-| One night. `radius` is the cam; the length the lever reads is its depth.
-}
step : (Int -> Float) -> Mech -> Mech
step radius m =
    let
        length =
            28 + round ((radius m.programme - 1.4) / 0.2)
    in
    if m.date >= length then
        { date = 1, programme = modBy 48 (m.programme + 1) }

    else
        { m | date = m.date + 1 }


{-| The 1461 days of one turn of the cam, from 1 January of a leap year, stepped night by night.
-}
cycle : Array Mech
cycle =
    List.range 1 1460
        |> List.foldl (\_ ( m, list ) -> ( step camRadius m, step camRadius m :: list )) ( Mech 1 0, [ Mech 1 0 ] )
        |> Tuple.second
        |> List.reverse
        |> Array.fromList


{-| Days the owner has added by hand up to day `n`: one for each century February without a 29th.
-}
corrections : Int -> Int
corrections n =
    let
        passed y =
            n >= Calendar.serial { year = y, month = 3, day = 1 }

        count =
            List.length (List.filter passed [ 2100, 2200, 2300 ])
    in
    if passed 1900 then
        count

    else
        count - 1


at : Int -> ( Int, Mech )
at n =
    let
        m =
            n + corrections n

        turns =
            floor (toFloat m / 1461)
    in
    ( turns, Array.get (m - 1461 * turns) cycle |> Maybe.withDefault (Mech 1 0) )


programme : Int -> Int
programme n =
    (Tuple.second (at n)).programme


date : Int -> Int
date n =
    (Tuple.second (at n)).date


month : Int -> Int
month n =
    modBy 12 (programme n) + 1


{-| Counted by the year train: one step each time the cam passes January.
-}
year : Int -> Int
year n =
    2000 + 4 * Tuple.first (at n) + programme n // 12


{-| `digit 1`, `digit 10` and so on.
-}
digit : Int -> Int -> Int
digit place n =
    modBy 10 (year n // place)


{-| The day star: 0 Monday to 6 Sunday. 1 January 2000 was a Saturday.
-}
weekday : Int -> Int
weekday n =
    modBy 7 (n + 5)


{-| The week star of 52, stepped every Monday; 0 is 52 at the top of the scale. Week 53 stands where week 1 does, and
the star must then not move on the next Monday: the owner sets it with the week corrector after such a year. The model
takes the star as corrected, so this is the ISO week.
-}
weekPosition : Int -> Int
weekPosition n =
    modBy 52 (Calendar.isoWeek n).week
