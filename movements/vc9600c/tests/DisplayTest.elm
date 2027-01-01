module DisplayTest exposing (suite)

{-| Every display of Show turns some part: the part's pose follows the display between the rest pose and another
state. Tolerances cover the grooves and steps of the mechanisms that drive the parts.
-}

import Assembly
import Expect
import Model exposing (State)
import Show
import Test exposing (Test, describe, test)


{-| Display, its value, the part that shows it and the allowed difference in degrees.
-}
displays : List ( String, State -> Float, ( String, Float ) )
displays =
    [ ( "hour", Show.hour, ( "hour-hand", 0.01 ) )
    , ( "minute", Show.minute, ( "minute-hand", 0.01 ) )
    , ( "zoneHour", Show.zoneHour, ( "zone-hour-hand", 0.01 ) )
    , ( "zoneMinute", Show.zoneMinute, ( "zone-minute-hand", 0.01 ) )
    , ( "city", Show.city, ( "astro.disc-city", 0.01 ) )
    , ( "date", Show.date, ( "date-hand", 0.01 ) )
    , ( "week", Show.week, ( "week-hand", 0.01 ) )
    , ( "equation", Show.equation, ( "equation-needle", 0.01 ) )
    , ( "culmination", Show.culmination, ( "culmination-needle", 1 ) )
    , ( "height", Show.height, ( "height-needle", 1 ) )
    , ( "declination", Show.declination, ( "declination-needle", 0.01 ) )
    , ( "sunPosition", Show.sunPosition, ( "sun-ring", 0.01 ) )
    , ( "sunrise", Show.sunrise, ( "sunrise-ring", 1 ) )
    , ( "sunset", Show.sunset, ( "sunset-ring", 1 ) )
    , ( "dayLength", Show.dayLength, ( "day-length-marker", 1 ) )
    , ( "moon", Show.moon, ( "astro.disc-moon", 0.01 ) )
    , ( "zodiac", Show.zodiac, ( "astro.disc-zodiac", 1 ) )
    , ( "sky", Show.sky, ( "back-sky-disc", 0.01 ) )
    , ( "chrono", Show.chrono, ( "back-chrono-hand", 0.01 ) )
    , ( "split", Show.split, ( "back-split-hand", 0.01 ) )
    , ( "counter", Show.counter, ( "back-counter-disc", 0.01 ) )
    , ( "starFigures", Show.starFigures, ( "back-star-disc", 0.01 ) )
    , ( "starTriangle", Show.starTriangle, ( "back-triangle-disc", 0.01 ) )
    , ( "reserve", Show.reserve, ( "back-reserve-disc", 0.01 ) )
    ]


later : State
later =
    let
        rest =
            Model.rest
    in
    { rest | civil = rest.civil + 40.3, zone = 3, chrono = 754, split = Just 301, reserve = 0.4 }


angle : State -> String -> Maybe Float
angle s id =
    Assembly.posesByModule s |> List.filter (\( i, _ ) -> i == id) |> List.head |> Maybe.map (Tuple.second >> .angle)


{-| How far the part's turn is from the display's, either way round, in degrees.
-}
miss : (State -> Float) -> String -> Maybe Float
miss shows id =
    let
        -- the moon disc carries two moons, so it repeats every half turn
        period =
            if id == "astro.disc-moon" then
                180

            else
                360
    in
    Maybe.map2
        (\a b ->
            let
                wrapped d =
                    abs (d - period * toFloat (round (d / period)))

                turned =
                    (b - a) * 180 / pi

                shown =
                    shows later - shows Model.rest
            in
            min (wrapped (turned - shown)) (wrapped (turned + shown))
        )
        (angle Model.rest id)
        (angle later id)


suite : Test
suite =
    describe "every display turns a part"
        (List.map
            (\( name, shows, ( id, tolerance ) ) ->
                test (name ++ " is shown by " ++ id) <|
                    \_ ->
                        case miss shows id of
                            Just off ->
                                off |> Expect.atMost tolerance

                            Nothing ->
                                Expect.fail (id ++ " is not posed")
            )
            displays
        )
