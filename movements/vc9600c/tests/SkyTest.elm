module SkyTest exposing (suite)

import Expect
import Sky
import Sky.Calendar as Calendar
import Sky.Map as Map
import Sky.Moon as Moon
import Sky.Sun as Sun
import Sky.World as World
import SkyReference as Reference
import Test exposing (Test, describe, test)


type alias Row =
    { civil : Float
    , longitude : Float
    , declination : Float
    , equation : Float
    , sidereal : Float
    , rise : Float
    , noon : Float
    , set : Float
    , height : Float
    , azimuth : Float
    , moonAge : Float
    , constellation : String
    , siriusTransit : Float
    , siriusRise : Float
    }


{-| The largest error of `ours` against the reference over all its dates.
-}
worst : (Row -> Float) -> (Float -> Float) -> Float
worst expected ours =
    Reference.sky
        |> List.map (\r -> abs (ours r.civil - expected r))
        |> List.maximum
        |> Maybe.withDefault 1.0e9


worstAngle : (Row -> Float) -> (Float -> Float) -> Float
worstAngle expected ours =
    Reference.sky
        |> List.map (\r -> abs (Sky.wrap180 (ours r.civil - expected r)))
        |> List.maximum
        |> Maybe.withDefault 1.0e9


minutes : Float -> Float
minutes m =
    m / 60


against : String -> Float -> (() -> Float) -> Test
against name limit error =
    test name <| \_ -> error () |> Expect.atMost limit


ephemeris : Test
ephemeris =
    describe "against PyEphem, 1990 to 2100"
        [ against "ecliptic longitude" 0.015 <| \_ -> worstAngle .longitude Sun.eclipticLongitude
        , against "declination" 0.01 <| \_ -> worst .declination Sun.declination
        , against "equation of time, minutes" 0.1 <| \_ -> worst .equation Sun.equationOfTime
        , against "sidereal time" 0.01 <| \_ -> worstAngle .sidereal Sky.localSidereal
        , against "sunrise" (minutes 0.5) <| \_ -> worst .rise Sun.sunrise
        , against "culmination" (minutes 0.2) <| \_ -> worst .noon Sun.culmination
        , against "sunset" (minutes 0.5) <| \_ -> worst .set Sun.sunset
        , against "height now" 0.02 <| \_ -> worst .height (Sun.horizontal >> .height)
        , against "azimuth now" 0.03 <| \_ -> worstAngle .azimuth (Sun.horizontal >> .azimuth)
        , against "moon age, days" 0.005 <| \_ -> worst .moonAge Moon.age
        , test "constellation of the sun" <|
            \_ ->
                List.map (.civil >> Sun.constellation) Reference.sky
                    |> Expect.equal (List.map .constellation Reference.sky)
        , against "seasons, days" 0.01 <|
            \_ ->
                Reference.seasons
                    |> List.map
                        (\r ->
                            let
                                name =
                                    case r.season of
                                        "Spring" ->
                                            Sun.Spring

                                        "Summer" ->
                                            Sun.Summer

                                        "Autumn" ->
                                            Sun.Autumn

                                        _ ->
                                            Sun.Winter
                            in
                            abs (Sun.seasonStart r.year name - r.civil)
                        )
                    |> List.maximum
                    |> Maybe.withDefault 1.0e9
        , against "Sirius on the meridian, hours (J2000 place)" (minutes 6) <|
            \_ -> worst .siriusTransit (\t -> Map.untilMeridian t 101.287)
        , against "Sirius rising, hours (no refraction, J2000 place)" (minutes 6) <|
            \_ -> worst .siriusRise (\t -> Map.untilRise t 101.287 -16.716 |> Maybe.withDefault -1)
        , test "the checks fail for a clock an hour off and a sun a day late" <|
            \_ ->
                Expect.all
                    [ \_ -> worstAngle .sidereal (\t -> Sky.localSidereal (t + 1 / 24)) |> Expect.greaterThan 14
                    , \_ -> worst .declination (\t -> Sun.declination (t + 1)) |> Expect.greaterThan 0.3
                    , \_ -> worst .moonAge Moon.mechanicalAge |> Expect.greaterThan 0.2
                    ]
                    ()
        ]


calendar : Test
calendar =
    describe "calendar"
        [ test "agrees with Python, 1900 to 2400" <|
            \_ ->
                Reference.calendar
                    |> List.map
                        (\r ->
                            let
                                d =
                                    Calendar.date r.n

                                iso =
                                    Calendar.isoWeek r.n
                            in
                            { n = Calendar.serial (Calendar.Date r.year r.month r.day)
                            , year = d.year
                            , month = d.month
                            , day = d.day
                            , weekday = Calendar.weekday r.n
                            , weekYear = iso.year
                            , week = iso.week
                            , dayOfYear = Calendar.dayOfYear r.n
                            }
                        )
                    |> Expect.equal Reference.calendar
        , test "date and serial are inverse for every day from 1900 to 2400" <|
            \_ ->
                List.range (Calendar.serial (Calendar.Date 1900 1 1)) (Calendar.serial (Calendar.Date 2400 12 31))
                    |> List.filter (\n -> Calendar.serial (Calendar.date n) /= n)
                    |> Expect.equal []
        , test "month lengths and leap phase" <|
            \_ ->
                ( List.map (\y -> Calendar.daysInMonth y 2) [ 1900, 2000, 2024, 2025, 2100 ]
                , Calendar.daysInMonth 2025 12
                , Calendar.leapPhase 2026
                )
                    |> Expect.equal ( [ 28, 29, 29, 28, 28 ], 31, 2 )
        ]


{-| 2025-08-29 10:10, as the press pictures show.
-}
press : Float
press =
    9372 + 10 / 24 + 10 / 1440


pressPicture : Test
pressPicture =
    describe "the press picture of 29 August 2025"
        [ test "date, week, weekday" <|
            \_ ->
                ( Calendar.date 9372, (Calendar.isoWeek 9372).week, Calendar.weekday 9372 )
                    |> Expect.equal ( Calendar.Date 2025 8 29, 35, 5 )
        , test "sunrise, sunset and day length, as far as the scales can be read" <|
            \_ ->
                Expect.all
                    [ \_ -> Sun.sunrise press |> Expect.within (Expect.Absolute (minutes 6)) (5 + 55 / 60)
                    , \_ -> Sun.sunset press |> Expect.within (Expect.Absolute (minutes 6)) (19 + 20 / 60)
                    , \_ -> Sun.dayLength press |> Expect.within (Expect.Absolute (minutes 10)) (13 + 20 / 60)
                    ]
                    ()
        , test "summer, sun in Leo, moon about six days old and near neaps" <|
            \_ ->
                Expect.all
                    [ \_ -> Sun.season press |> Expect.equal Sun.Summer
                    , \_ -> Sun.constellation press |> Expect.equal "Leo"
                    , \_ -> Moon.age press |> Expect.within (Expect.Absolute 0.05) 6.13
                    , \_ -> Moon.springness (Moon.age press) |> Expect.lessThan 0.15
                    ]
                    ()
        , test "the sky disc stands as in the back picture (fitted 8.35 degrees) within an hour" <|
            \_ -> Sky.wrap180 (Map.discAngle press - 8.35) |> abs |> Expect.atMost 15
        ]


displays : Test
displays =
    describe "displays"
        [ test "the culmination and noon height scales cover the year" <|
            \_ ->
                let
                    days =
                        List.map toFloat (List.range 9132 9496)

                    range f =
                        ( List.minimum (List.map f days) |> Maybe.withDefault 0
                        , List.maximum (List.map f days) |> Maybe.withDefault 0
                        )

                    ( early, late ) =
                        range Sun.culmination

                    ( low, high ) =
                        range Sun.noonHeight
                in
                Expect.all
                    [ \_ -> early |> Expect.within (Expect.Absolute (minutes 1)) (12 + minutes 19)
                    , \_ -> late |> Expect.within (Expect.Absolute (minutes 1)) (12 + minutes 50)
                    , \_ -> low |> Expect.within (Expect.Absolute 0.1) 20.4
                    , \_ -> high |> Expect.within (Expect.Absolute 0.1) 67.2
                    ]
                    ()
        , test "the sun enters thirteen constellations in order, each when it says" <|
            \_ ->
                let
                    list =
                        Sun.entries 2025
                in
                Expect.all
                    [ \_ -> List.length list |> Expect.equal 13
                    , \_ ->
                        List.map (\( _, t ) -> Sun.constellation (t + 0.01)) list
                            |> Expect.equal (List.map Tuple.first list)
                    , \_ -> List.all (\( _, t ) -> (Calendar.date (floor t)).year == 2025) list |> Expect.equal True
                    ]
                    ()
        , test "the moon train loses one day in 122 years" <|
            \_ ->
                let
                    lunations =
                        122 * 365.2425 / 29.530588861
                in
                lunations * (Moon.trainLunation - 29.530588861) |> Expect.within (Expect.Absolute 0.01) 1
        , test "a star on the meridian lies on the marker and needs no time" <|
            \_ ->
                let
                    ra =
                        Sky.localSidereal press

                    ( x, y ) =
                        Map.starPoint (Map.discAngle press) ra 0

                    onMarker =
                        Map.radius 0
                in
                Expect.all
                    [ \_ -> x |> Expect.within (Expect.Absolute 1.0e-6) (onMarker * cos (degrees Map.markerAngle))
                    , \_ -> y |> Expect.within (Expect.Absolute 1.0e-6) (onMarker * sin (degrees Map.markerAngle))
                    , \_ -> Map.untilMeridian press ra |> Expect.within (Expect.Absolute 1.0e-6) 0
                    ]
                    ()
        , test "the horizon passes the equator due east and west" <|
            \_ ->
                let
                    distance ( x, y ) =
                        sqrt (x * x + y * y)
                in
                Expect.all
                    [ \_ -> distance (Map.horizonPoint 90) |> Expect.within (Expect.Absolute 1.0e-6) Map.equatorRadius
                    , \_ -> distance (Map.horizonPoint 0) |> Expect.within (Expect.Absolute 1.0e-6) (Map.radius 43.796)
                    ]
                    ()
        , test "24 cities, one per hour" <|
            \_ ->
                List.map (Tuple.second >> World.cityHours press) World.cities
                    |> List.map (\h -> floor h)
                    |> List.sort
                    |> Expect.equal (List.range 0 23)
        ]


suite : Test
suite =
    describe "Sky" [ ephemeris, calendar, pressPicture, displays ]
