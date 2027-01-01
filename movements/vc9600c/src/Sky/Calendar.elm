module Sky.Calendar exposing (Date, date, dayOfYear, daysInMonth, isoWeek, leapPhase, serial, weekday)

{-| The Gregorian calendar, exact. A day number is whole days since 2000-01-01.
-}


type alias Date =
    { year : Int, month : Int, day : Int }


{-| Days since 2000-01-01 of a date. Counts years from March, so that the leap day comes last.
-}
serial : Date -> Int
serial d =
    let
        y =
            if d.month <= 2 then
                d.year - 1

            else
                d.year

        era =
            y // 400

        yoe =
            y - era * 400

        doy =
            (153 * modBy 12 (d.month + 9) + 2) // 5 + d.day - 1
    in
    era * 146097 + yoe * 365 + yoe // 4 - yoe // 100 + doy - 730425


date : Int -> Date
date n =
    let
        z =
            n + 730425

        era =
            z // 146097

        doe =
            z - era * 146097

        yoe =
            (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365

        doy =
            doe - (365 * yoe + yoe // 4 - yoe // 100)

        mp =
            (5 * doy + 2) // 153

        month =
            modBy 12 (mp + 2) + 1
    in
    { year =
        if month <= 2 then
            yoe + era * 400 + 1

        else
            yoe + era * 400
    , month = month
    , day = doy - (153 * mp + 2) // 5 + 1
    }


{-| ISO weekday: 1 is Monday, 7 Sunday.
-}
weekday : Int -> Int
weekday n =
    modBy 7 (n + 5) + 1


{-| 1 for 1 January.
-}
dayOfYear : Int -> Int
dayOfYear n =
    n - serial (Date (date n).year 1 1) + 1


{-| ISO 8601 week and the year it belongs to: the week's Thursday decides.
-}
isoWeek : Int -> { year : Int, week : Int }
isoWeek n =
    let
        thursday =
            n - weekday n + 4
    in
    { year = (date thursday).year, week = (dayOfYear thursday - 1) // 7 + 1 }


{-| Place in the four-year cycle: 0 in a year divisible by four.
-}
leapPhase : Int -> Int
leapPhase year =
    modBy 4 year


daysInMonth : Int -> Int -> Int
daysInMonth year month =
    serial (Date (year + month // 12) (modBy 12 month + 1) 1) - serial (Date year month 1)
