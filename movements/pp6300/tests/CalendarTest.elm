module CalendarTest exposing (suite)

{-| The perpetual calendar against plain arithmetic.

The watch knows a leap year every fourth year. Its calendar is therefore the
Julian one, set to agree with the civil calendar now: every day of 400 years is
compared with the textbook Julian date, and the differences from civil dates in
2100, 2200 and 2300 are stated one by one. The lengths of the months are read
back from the grand lever on the cams as drawn, so that a wrong notch shows.

-}

import Calendar
import Calendar.Mechanism as Mechanism exposing (Cams, Reading, Setting)
import Calendar.Motion as Motion
import Civil exposing (Date)
import Expect
import State exposing (Corrector(..), State)
import Test exposing (Test, describe, test)


day : Int -> Int -> Int -> Int
day y m d =
    Civil.days { year = y, month = m, day = d }


{-| The Julian date of a day number (days since 1970).
-}
julian : Int -> Date
julian n =
    let
        c =
            n + 2440588 + 32082

        d =
            (4 * c + 3) // 1461

        e =
            c - (1461 * d) // 4

        m =
            (5 * e + 2) // 153
    in
    { day = e - (153 * m + 2) // 5 + 1
    , month = m + 3 - 12 * (m // 10)
    , year = d - 4800 + m // 10
    }


{-| Set right on 1 January 2000.
-}
setting : Setting
setting =
    (State.initial (toFloat (day 2000 1 1) * 86400)).calendar


{-| The watch run day by day on month lengths read from the lever, and the
first day on which it differs from the Julian date.
-}
firstDifference : Cams -> Maybe Int
firstDifference drawn =
    let
        c =
            Motion.monthCams drawn

        table =
            List.concatMap (\y -> List.map (\m -> Motion.monthDays c m y) (List.range 1 12)) (List.range 0 7)

        length month year =
            List.drop (12 * modBy 8 year + month - 1) table |> List.head |> Maybe.withDefault 0

        start =
            day 2000 1 1

        step n ( date, month, year ) =
            if n >= 146097 then
                Nothing

            else
                let
                    want =
                        julian (start + n)
                in
                if ( date, month, year ) /= ( want.day, want.month, want.year ) then
                    Just (start + n)

                else if date >= length month year then
                    step (n + 1)
                        (if month == 12 then
                            ( 1, 1, year + 1 )

                         else
                            ( 1, month + 1, year )
                        )

                else
                    step (n + 1) ( date + 1, month, year )

        s =
            julian start
    in
    step 0 ( s.day, s.month, s.year )


reading : Int -> Reading
reading =
    Mechanism.settle Mechanism.cams setting


{-| The mechanism set to the Julian date of the same day, 13 days behind the
civil one in 2000.
-}
julianSetting : Setting
julianSetting =
    let
        s =
            julian (day 2000 1 1)
    in
    { setting | date = s.day, month = s.month, year = s.year }


at : String -> State
at text =
    let
        t =
            Maybe.withDefault 0 (Civil.parse text)
    in
    State.initial (t - 86400) |> (\s -> { s | seconds = t })


near : Float -> Float -> Expect.Expectation
near =
    Expect.within (Expect.Absolute 0.02)


suite : Test
suite =
    describe "Perpetual calendar"
        [ test "the lever on the drawn cams gives every month its length over the eight years of the cam" <|
            \_ ->
                List.concatMap (\y -> List.map (\m -> Motion.monthDays (Motion.monthCams Mechanism.cams) m y) (List.range 1 12)) (List.range 2024 2031)
                    |> Expect.equal
                        (List.concatMap
                            (\y -> List.map (\m -> Civil.monthLength y m) (List.range 1 12))
                            (List.range 2024 2031)
                        )
        , test "and the calendar's rule agrees with the lever" <|
            \_ ->
                List.concatMap (\y -> List.map (\m -> Mechanism.length Mechanism.cams m y - Motion.monthDays (Motion.monthCams Mechanism.cams) m y) (List.range 1 12)) (List.range 0 7)
                    |> List.all ((==) 0)
                    |> Expect.equal True
        , test "146,097 midnights follow the lever's month lengths exactly as a Julian calendar" <|
            \_ ->
                firstDifference Mechanism.cams |> Expect.equal Nothing
        , test "a planted wrong notch (April with 31 days) is found on the Julian 1 May 2000" <|
            \_ ->
                firstDifference { months = [ 31, 27, 31, 31, 31, 30, 31, 31, 30, 31, 30, 31 ], years = Mechanism.cams.years }
                    |> Expect.equal (Just (day 2000 5 14))
        , test "a planted wrong land on the four-year cam is found at the end of February 2001" <|
            \_ ->
                firstDifference { months = Mechanism.cams.months, years = [ 29, 29, 28, 28 ] }
                    |> Expect.equal (Just (day 2001 3 14))
        , test "every day for 400 years the closed rule gives the Julian date, and the day star the civil weekday" <|
            \_ ->
                let
                    wrong n =
                        let
                            got =
                                Mechanism.settle Mechanism.cams julianSetting n

                            want =
                                julian n
                        in
                        got.date /= want.day || got.month /= want.month || got.year /= want.year || got.weekday /= Civil.weekday n
                in
                List.range (day 2000 1 1) (day 2400 1 1)
                    |> List.filter wrong
                    |> List.length
                    |> Expect.equal 0
        , test "set right today, it reads civil dates until 2100 and then falls behind by one, two and three days" <|
            \_ ->
                let
                    shows y m d =
                        let
                            r =
                                reading (day y m d)
                        in
                        ( r.date, r.month, r.year )
                in
                [ shows 2000 2 29
                , shows 2099 12 31
                , shows 2100 2 28
                , shows 2100 3 1
                , shows 2100 3 2
                , shows 2199 7 4
                , shows 2200 3 2
                , shows 2250 7 4
                , shows 2300 3 3
                , shows 2350 7 4
                , shows 2400 3 1
                ]
                    |> Expect.equal
                        [ ( 29, 2, 2000 )
                        , ( 31, 12, 2099 )
                        , ( 28, 2, 2100 )
                        , ( 29, 2, 2100 )
                        , ( 1, 3, 2100 )
                        , ( 3, 7, 2199 )
                        , ( 29, 2, 2200 )
                        , ( 2, 7, 2250 )
                        , ( 29, 2, 2300 )
                        , ( 1, 7, 2350 )
                        , ( 27, 2, 2400 )
                        ]
        , test "three presses of the date corrector on 1 March 2100 put it right" <|
            \_ ->
                List.foldl (\_ -> Mechanism.correct DateCorrector) (reading (day 2100 3 1)) (List.range 1 3)
                    |> (\r -> ( r.date, r.month, r.year ))
                    |> Expect.equal ( 1, 3, 2100 )
        , test "a date left beyond the month's end runs to the first at the next midnight" <|
            \_ ->
                Mechanism.advance Mechanism.cams 1 { weekday = 0, date = 31, month = 4, year = 2027, moon = 0 }
                    |> (\r -> ( r.date, r.month, r.weekday ))
                    |> Expect.equal ( 1, 5, 1 )
        , test "midnight at the end of February: the date runs 28 to 1 in a fifth of a second, then the month turns" <|
            \_ ->
                let
                    base =
                        at "2027-03-01T00:00"

                    shown t =
                        Motion.motion { base | seconds = base.seconds + t }

                    moments =
                        List.map shown [ -1, 0.05, 0.1, 0.15, 0.2, 0.3, 0.4, 3 ]

                    rising list =
                        List.map2 (\a b -> b - a) list (List.drop 1 list) |> List.all (\x -> x > -1.0e-6)

                    -- the date past 31 is the next month's 1
                    unwrapped =
                        List.map
                            (\m ->
                                if m.date < 10 then
                                    m.date + 31

                                else
                                    m.date
                            )
                            moments
                in
                Expect.all
                    [ \_ -> rising unwrapped |> Expect.equal True
                    , \_ -> List.map (.date >> round) [ shown -1, shown 0.2, shown 3 ] |> Expect.equal [ 28, 1, 1 ]
                    , \_ -> List.map (.month >> round) [ shown -1, shown 0.05, shown 0.4 ] |> Expect.equal [ 2, 2, 3 ]
                    , \_ -> List.map (.weekday >> round >> modBy 7) [ shown -1, shown 0.4 ] |> Expect.equal [ 6, 0 ]
                    , \_ -> (shown 0.1).date |> Expect.all [ Expect.greaterThan 28, Expect.lessThan 32 ]
                    ]
                    ()
        , test "by day the hands show the civil calendar at each month end, until the 29 February the watch adds in 2100" <|
            \_ ->
                let
                    ends =
                        List.concatMap
                            (\y -> List.concatMap (\m -> [ day y m 1, day y m 1 - 1 ]) (List.range 1 12))
                            [ 2027, 2028, 2029, 2030, 2100 ]

                    wrong n =
                        let
                            d =
                                Civil.date n

                            state =
                                State.initial (toFloat (n - 1) * 86400)
                                    |> (\s -> { s | seconds = toFloat n * 86400 + 43200 })

                            h =
                                Calendar.hands state

                            step angle count =
                                modBy count (round (angle * toFloat count / (2 * pi)))

                            leap =
                                round ((h.leapYear * 2 / pi) - 0.5)

                            -- the year turns on 31 December's evening
                            yearEnd =
                                d.month == 12 && d.day == 31
                        in
                        (modBy 31 (round (h.date * 31 / (2 * pi) - 0.5)) /= d.day - 1)
                            || (step h.month 12 /= d.month - 1)
                            || (step h.day 7 /= Civil.weekday n)
                            || (not yearEnd && leap /= modBy 4 (d.year - 1))
                in
                List.filter wrong ends |> List.map Civil.date |> Expect.equal [ Date 2100 3 1 ]
        , test "the 24-hour subdial: 24 at the bottom, both hands clockwise" <|
            \_ ->
                let
                    h =
                        Calendar.hands (at "2027-06-10T06:15:00")
                in
                Expect.all [ \_ -> near (pi + pi / 2 + pi / 48) h.hour24, \_ -> near (pi / 2) h.minute ] ()
        , test "the moon steps once a midnight, 59 teeth for two moons, a day out in about 2.6 years" <|
            \_ ->
                let
                    age n =
                        toFloat (reading n).moon / 2

                    sky n =
                        (toFloat n - 10962.76) / 29.530589

                    -- the error, in days, after whole lunations
                    drift n =
                        let
                            turns =
                                sky n - sky (day 2000 1 1)

                            disc =
                                toFloat (n - day 2000 1 1) / 29.5

                            over =
                                disc - turns
                        in
                        over * 29.530589
                in
                Expect.all
                    [ \_ -> (reading (day 2000 1 2)).moon |> Expect.equal (modBy 59 ((reading (day 2000 1 1)).moon + 1))
                    , \_ -> drift (day 2000 1 1 + 964) |> Expect.within (Expect.Absolute 0.05) 1
                    , \_ -> age (day 2000 1 1) |> Expect.atMost 29.5
                    ]
                    ()
        , test "each corrector steps its own display; only the date corrector turns another, and never the year" <|
            \_ ->
                let
                    r =
                        { weekday = 6, date = 31, month = 12, year = 2027, moon = 58 }
                in
                List.map (\c -> Mechanism.correct c r) [ DayCorrector, DateCorrector, MonthCorrector, MoonCorrector, YearForward, YearBack ]
                    |> Expect.equal
                        [ { r | weekday = 0 }
                        , { r | date = 1, month = 1 }
                        , { r | month = 1 }
                        , { r | moon = 0 }
                        , { r | year = 2028 }
                        , { r | year = 2026 }
                        ]
        ]
