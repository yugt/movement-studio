module Civil exposing (Date, DateTime, date, days, isLeap, monthLength, parse, seconds, weekday)

{-| The proleptic Gregorian calendar on plain numbers. Time is local civil time
in seconds since 1970-01-01T00:00, with no zones and no leap seconds.
-}


type alias Date =
    { year : Int, month : Int, day : Int }


type alias DateTime =
    { year : Int, month : Int, day : Int, hour : Int, minute : Int, second : Float }


isLeap : Int -> Bool
isLeap year =
    modBy 4 year == 0 && (modBy 100 year /= 0 || modBy 400 year == 0)


monthLength : Int -> Int -> Int
monthLength year month =
    if month == 2 then
        if isLeap year then
            29

        else
            28

    else if List.member month [ 4, 6, 9, 11 ] then
        30

    else
        31


{-| Days since 1970-01-01.
-}
days : Date -> Int
days d =
    let
        y =
            if d.month <= 2 then
                d.year - 1

            else
                d.year

        era =
            floor (toFloat y / 400)

        yoe =
            y - era * 400

        doy =
            (153 * modBy 12 (d.month + 9) + 2) // 5 + d.day - 1

        doe =
            yoe * 365 + yoe // 4 - yoe // 100 + doy
    in
    era * 146097 + doe - 719468


date : Int -> Date
date n =
    let
        z =
            n + 719468

        era =
            floor (toFloat z / 146097)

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
        yoe
            + era
            * 400
            + (if month <= 2 then
                1

               else
                0
              )
    , month = month
    , day = doy - (153 * mp + 2) // 5 + 1
    }


{-| 0 is Monday.
-}
weekday : Int -> Int
weekday n =
    modBy 7 (n + 3)


seconds : DateTime -> Float
seconds t =
    toFloat (days { year = t.year, month = t.month, day = t.day }) * 86400 + toFloat (t.hour * 3600 + t.minute * 60) + t.second


{-| `2026-03-14T10:08:42`, with the seconds or the whole time optional.
-}
parse : String -> Maybe Float
parse text =
    let
        numbers separator =
            String.split separator >> List.map String.toInt

        ( day, time ) =
            case String.split "T" text of
                [ d, t ] ->
                    ( d, t )

                _ ->
                    ( text, "00:00" )

        clock =
            case String.split ":" time of
                [ h, m ] ->
                    Maybe.map3 (\a b c -> ( a, b, c )) (String.toInt h) (String.toInt m) (Just 0)

                [ h, m, s ] ->
                    Maybe.map3 (\a b c -> ( a, b, c )) (String.toInt h) (String.toInt m) (String.toFloat s)

                _ ->
                    Nothing
    in
    case ( numbers "-" day, clock ) of
        ( [ Just y, Just mo, Just d ], Just ( h, m, s ) ) ->
            if mo >= 1 && mo <= 12 && d >= 1 && d <= monthLength y mo && h >= 0 && h < 24 && m >= 0 && m < 60 && s >= 0 && s < 60 then
                Just (seconds (DateTime y mo d h m s))

            else
                Nothing

        _ ->
            Nothing
