module Drive exposing
    ( advance
    , blows
    , chronoPush
    , chronoSplit
    , dateText
    , fromPosix
    , parseDate
    , strikeDuration
    , struck
    , wind
    )

{-| What the controls do to the State. Modules turn the State into motion; the arithmetic of a strike or a
chronograph press is here, one function each.
-}

import Base.Going.Barrel exposing (runSeconds)
import Base.Tourbillon as Tourbillon
import Model exposing (State, Strike)
import Time


{-| `dt` seconds pass on screen, `speed` times as many on the watch. A strike sounds in real time.
The spring lasts `runSeconds` of running; when it is down the watch stops.
-}
advance : Float -> Float -> State -> State
advance dt speed s =
    let
        t =
            min (dt * speed) (s.reserve * runSeconds)

        -- The balance runs continuously. Only the angle released by the
        -- escapement advances the train, the coupled counter and the drum.
        travel =
            ((Tourbillon.angles s.running).cage - (Tourbillon.angles (s.running + t)).cage) / degrees 6

        winding =
            Maybe.map .button s.press == Just "wind"

        -- Reserve measures remaining running time, not the small recoil
        -- during unlocking (which can briefly reverse the drum at full wind).
        reserve =
            if winding then
                min 1 (s.reserve + dt / windingSeconds)

            else
                max 0 (s.reserve - t / runSeconds)

        strike =
            Maybe.map (\k -> { k | seconds = k.seconds + dt }) s.strike
    in
    { s
        | press =
            s.press
                |> Maybe.map (\p -> { p | seconds = p.seconds + dt })
                |> Maybe.andThen
                    (\p ->
                        if p.seconds < held p.button && not (p.button == "wind" && reserve >= 1) then
                            Just p

                        else
                            Nothing
                    )
        , running = s.running + t
        , civil = s.civil + travel / 86400
        , chrono =
            if s.chronoOn then
                s.chrono + travel

            else
                s.chrono
        , reserve = reserve
        , strike =
            case strike of
                Just k ->
                    if k.seconds < strikeDuration k then
                        strike

                    else
                        Nothing

                Nothing ->
                    Nothing
    }


{-| Seconds of winding from run down to full, slow enough to see the crown turn.
-}
windingSeconds : Float
windingSeconds =
    12


{-| How long a control stays worked, in seconds.
-}
held : String -> Float
held button =
    if button == "wind" then
        windingSeconds

    else
        0.4


push : String -> State -> State
push button s =
    { s | press = Just { button = button, seconds = 0, released = Nothing } }


{-| Turns the crown until the spring is full; modules read the winding from `reserve`.
-}
wind : State -> State
wind s =
    if s.strike /= Nothing || s.crown /= 0 then
        s

    else
        push "wind" s


{-| The lower pusher: start, stop, reset and round again, one step of the column wheel each. A held split hand
stays held through a reset.
-}
chronoPush : State -> State
chronoPush s =
    push "start" <|
        if s.chronoOn then
            -- stopped at once, it still has to count as stopped and not as reset
            { s | chronoOn = False, chrono = max 1.0e-3 s.chrono }

        else if s.chrono > 0 then
            { s | chrono = 0 }

        else
            { s | chronoOn = True }


{-| The upper pusher: holds the split hand, then releases it.
-}
chronoSplit : State -> State
chronoSplit s =
    case s.split of
        Just held_ ->
            { s | split = Nothing, press = Just { button = "split", seconds = 0, released = Just held_ } }

        Nothing ->
            push "split" { s | split = Just s.chrono }


{-| Starts a strike of the time shown, unless one is sounding.
-}
struck : State -> State
struck s =
    case s.strike of
        Just _ ->
            s

        Nothing ->
            let
                minutes =
                    floor ((s.civil - toFloat (floor s.civil)) * 1440 + 1.0e-6)
            in
            { s
                | press =
                    if Maybe.map .button s.press == Just "wind" then
                        Nothing

                    else
                        s.press
                , strike =
                    Just
                        { seconds = 0
                        , hours = modBy 12 (minutes // 60 + 11) + 1
                        , quarters = modBy 60 minutes // 15
                        , minutes = modBy 15 minutes
                        , full = not s.hoursOnly
                        }
            }



-- The Westminster phrases as gongs 0 (B, lowest), 1 (E), 2 (F sharp), 3 (G sharp).


phrases : Int -> List (List Int)
phrases quarters =
    case quarters of
        1 ->
            [ [ 3, 2, 1, 0 ] ]

        2 ->
            [ [ 1, 3, 2, 0 ], [ 1, 2, 3, 1 ] ]

        3 ->
            [ [ 3, 1, 2, 0 ], [ 0, 2, 3, 1 ], [ 3, 2, 1, 0 ] ]

        _ ->
            []


{-| (seconds from the start, gong) of every hammer blow.
-}
blows : Strike -> List ( Float, Int )
blows k =
    let
        row start step gongs =
            List.indexedMap (\i g -> ( start + step * toFloat i, g )) gongs

        after list start =
            List.reverse list |> List.head |> Maybe.map (Tuple.first >> (+) 1.4) |> Maybe.withDefault start

        hours =
            row 0.3 1.1 (List.repeat k.hours 0)

        quarters =
            List.foldl
                (\phrase done -> done ++ row (after done (after hours 0)) 0.55 phrase)
                []
                (phrases k.quarters)

        minutes =
            row (after quarters (after hours 0)) 0.7 (List.repeat k.minutes 3)
    in
    if k.full then
        hours ++ quarters ++ minutes

    else
        hours


strikeDuration : Strike -> Float
strikeDuration k =
    (List.reverse (blows k) |> List.head |> Maybe.map Tuple.first |> Maybe.withDefault 0) + 2



-- Civil time


{-| Civil time of Geneva without summer time (UTC+1), in days since 2000-01-01 00:00.
-}
fromPosix : Time.Posix -> Float
fromPosix now =
    (toFloat (Time.posixToMillis now) / 1000 - 946684800 + 3600) / 86400



-- Days since 2000-01-01 of a Gregorian date, and back (H. Hinnant's era arithmetic).


fromDate : Int -> Int -> Int -> Int
fromDate year month day =
    let
        y =
            if month <= 2 then
                year - 1

            else
                year

        era =
            y // 400

        yoe =
            y - era * 400

        doy =
            (153 * modBy 12 (month + 9) + 2) // 5 + day - 1
    in
    era * 146097 + yoe * 365 + yoe // 4 - yoe // 100 + doy - 730425


toDate : Int -> ( Int, Int, Int )
toDate days =
    let
        z =
            days + 730425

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
            if mp < 10 then
                mp + 3

            else
                mp - 9

        year =
            yoe + era * 400
    in
    ( if month <= 2 then
        year + 1

      else
        year
    , month
    , doy - (153 * mp + 2) // 5 + 1
    )


{-| "2025-08-29T10:10", as a datetime-local field writes it. Years 1600 to 9999.
-}
dateText : Float -> String
dateText civil =
    let
        minutes =
            floor (civil * 1440 + 1.0e-6)

        days =
            floor (toFloat minutes / 1440)

        ( y, m, d ) =
            toDate days

        of_ n =
            String.padLeft 2 '0' (String.fromInt n)

        left =
            minutes - days * 1440
    in
    String.fromInt y ++ "-" ++ of_ m ++ "-" ++ of_ d ++ "T" ++ of_ (left // 60) ++ ":" ++ of_ (modBy 60 left)


parseDate : String -> Maybe Float
parseDate value =
    case String.split "T" value of
        [ date, time ] ->
            case ( List.filterMap String.toInt (String.split "-" date), List.filterMap String.toInt (List.take 2 (String.split ":" time)) ) of
                ( [ y, m, d ], [ hour, minute ] ) ->
                    if y >= 1600 && y <= 9999 then
                        Just (toFloat (fromDate y m d) + toFloat (hour * 60 + minute) / 1440)

                    else
                        Nothing

                _ ->
                    Nothing

        _ ->
            Nothing
