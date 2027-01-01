module Calendar.Mechanism exposing
    ( Cams
    , Reading
    , Setting
    , advance
    , cams
    , correct
    , length
    , rest
    , settle
    )

{-| What the perpetual calendar reads, by the rule of its cams alone. It knows
the length of a month only from how deep the grand lever's feeler falls, and a
leap year only from the four-year cam: every fourth year, so that 2100, 2200
and 2300 get a 29 February that the civil calendar does not have.
-}

import State exposing (Corrector(..), Setting)


type alias Setting =
    State.Setting


type alias Reading =
    { weekday : Int, date : Int, month : Int, year : Int, moon : Int }


{-| The radius of each step, as the number of days it lets the month have. The
programme cam has twelve, with a gap at February; the four-year cam under it
has four, one to a year, and shows through the gap.
-}
type alias Cams =
    { months : List Int, years : List Int }


cams : Cams
cams =
    { months = [ 31, 27, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 ]
    , years = [ 29, 28, 28, 28 ]
    }


pick : Int -> List Int -> Int
pick i list =
    List.drop i list |> List.head |> Maybe.withDefault 31


{-| The days of a month as the feeler finds them: the higher of the two cams.
-}
length : Cams -> Int -> Int -> Int
length c month year =
    max (pick (month - 1) c.months) (pick (modBy 4 year) c.years)


nextMonth : Reading -> Reading
nextMonth r =
    if r.month == 12 then
        { r | date = 1, month = 1, year = modBy 10000 (r.year + 1) }

    else
        { r | date = 1, month = r.month + 1 }


cycleDays : Cams -> Int
cycleDays c =
    List.sum
        (List.concatMap (\y -> List.map (\m -> length c m y) (List.range 1 12)) (List.range 0 3))


{-| `n` midnights later. A date beyond the month's last, as a corrector can
leave it, runs to the first at the next midnight.
-}
advance : Cams -> Int -> Reading -> Reading
advance c n start =
    let
        cycle =
            cycleDays c

        -- Whole four-year turns of the cams, once the date is a real one.
        walk left r =
            if left <= 0 then
                r

            else if left >= cycle && r.date <= length c r.month r.year then
                walk (modBy cycle left) { r | year = modBy 10000 (r.year + 4 * (left // cycle)) }

            else
                let
                    toFirst =
                        max 1 (length c r.month r.year - r.date + 1)
                in
                if left >= toFirst then
                    walk (left - toFirst) (nextMonth r)

                else
                    { r | date = r.date + left }

        -- The day star and the moon only count midnights.
        counted r =
            { r | weekday = modBy 7 (start.weekday + n), moon = modBy 59 (start.moon + n) }

        -- Setting the hands back is taken to undo the midnights.
        from =
            if n >= 0 then
                ( n, start )

            else
                ( modBy cycle n, { start | year = modBy 10000 (start.year + 4 * ((n - modBy cycle n) // cycle)) } )
    in
    counted (walk (Tuple.first from) (Tuple.second from))


{-| What the calendar reads once the jump of a day number is over.
-}
settle : Cams -> Setting -> Int -> Reading
settle c s day =
    advance c (day - s.day) { weekday = s.weekday, date = s.date, month = s.month, year = s.year, moon = s.moon }


{-| The reading after one press of a corrector. Only the date corrector turns
another display: past 31 the date star turns the month on, never the year.
-}
correct : Corrector -> Reading -> Reading
correct which r =
    case which of
        DayCorrector ->
            { r | weekday = modBy 7 (r.weekday + 1) }

        DateCorrector ->
            if r.date >= 31 then
                { r | date = 1, month = modBy 12 r.month + 1 }

            else
                { r | date = r.date + 1 }

        MonthCorrector ->
            { r | month = modBy 12 r.month + 1 }

        MoonCorrector ->
            { r | moon = modBy 59 (r.moon + 1) }

        YearForward ->
            { r | year = modBy 10000 (r.year + 1) }

        YearBack ->
            { r | year = modBy 10000 (r.year - 1) }


{-| A setting that reads `r` on a day number.
-}
rest : Int -> Reading -> Setting
rest day r =
    { day = day, weekday = r.weekday, date = r.date, month = r.month, year = r.year, moon = r.moon }
