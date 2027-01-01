module Sky.Sun exposing
    ( Season(..)
    , constellation
    , constellations
    , culmination
    , dayLength
    , declination
    , eclipticLongitude
    , entries
    , equationOfTime
    , horizontal
    , noonHeight
    , season
    , seasonStart
    , sunrise
    , sunset
    )

{-| The sun, after the low precision series of Meeus, Astronomical Algorithms, chapter 25.
Functions of `civil` give the value at that instant; those named for an event of the day use the day
`civil` falls on and answer in civil hours.
-}

import Sky exposing (latitude, longitude)
import Sky.Calendar as Calendar


type alias Sun =
    { lambda : Float, ra : Float, dec : Float, equation : Float }


sun : Float -> Sun
sun civil =
    let
        t =
            Sky.centuries civil

        mean =
            280.46646 + 36000.76983 * t + 0.0003032 * t * t

        anomaly =
            degrees (357.52911 + 35999.05029 * t - 0.0001537 * t * t)

        centre =
            (1.914602 - 0.004817 * t - 0.000014 * t * t)
                * sin anomaly
                + (0.019993 - 0.000101 * t)
                * sin (2 * anomaly)
                + 0.000289
                * sin (3 * anomaly)

        node =
            degrees (125.04 - 1934.136 * t)

        nutation =
            -0.00478 * sin node

        lambda =
            Sky.wrap 360 (mean + centre - 0.00569 + nutation)

        tilt =
            degrees (23.439291 - 0.0130042 * t + 0.00256 * cos node)

        ra =
            atan2 (cos tilt * sin (degrees lambda)) (cos (degrees lambda)) * 180 / pi
    in
    { lambda = lambda
    , ra = Sky.wrap 360 ra
    , dec = asin (sin tilt * sin (degrees lambda)) * 180 / pi
    , equation = 4 * Sky.wrap180 (mean - 0.0057183 - ra + nutation * cos tilt)
    }


{-| Apparent, of the date.
-}
eclipticLongitude : Float -> Float
eclipticLongitude =
    sun >> .lambda


declination : Float -> Float
declination =
    sun >> .dec


{-| Minutes by which sun time is ahead of mean time.
-}
equationOfTime : Float -> Float
equationOfTime =
    sun >> .equation


startOfDay : Float -> Float
startOfDay =
    floor >> toFloat


{-| Civil hours of mean noon in Geneva, before the equation of time.
-}
meanNoon : Float
meanNoon =
    12 + Sky.utcOffset - longitude / 15


{-| When the sun crosses the meridian, in civil hours.
-}
culmination : Float -> Float
culmination civil =
    meanNoon - equationOfTime (startOfDay civil + meanNoon / 24) / 60


{-| Of the sun's centre at culmination, without refraction.
-}
noonHeight : Float -> Float
noonHeight civil =
    90 - abs (latitude - declination (startOfDay civil + culmination civil / 24))


{-| Upper limb on a sea level horizon with standard refraction. `side` is -1 for rising, 1 for setting.
Two passes: the first finds the event roughly, the second takes the sun's place at that time.
-}
crossing : Float -> Float -> Float
crossing side civil =
    let
        improve hours =
            let
                s =
                    sun (startOfDay civil + hours / 24)

                lat =
                    degrees latitude

                dec =
                    degrees s.dec

                arc =
                    (sin (degrees -0.833) - sin lat * sin dec) / (cos lat * cos dec)
            in
            meanNoon - s.equation / 60 + side * acos (clamp -1 1 arc) * 12 / pi
    in
    improve (improve meanNoon)


sunrise : Float -> Float
sunrise =
    crossing -1


sunset : Float -> Float
sunset =
    crossing 1


{-| Hours.
-}
dayLength : Float -> Float
dayLength civil =
    sunset civil - sunrise civil


{-| Where the sun is now: `height` above the horizon (no refraction) and `azimuth` from north through east.
-}
horizontal : Float -> { height : Float, azimuth : Float }
horizontal civil =
    let
        s =
            sun civil

        hour =
            degrees (Sky.localSidereal civil - s.ra)

        lat =
            degrees latitude

        dec =
            degrees s.dec
    in
    { height = asin (sin lat * sin dec + cos lat * cos dec * cos hour) * 180 / pi
    , azimuth =
        Sky.wrap 360
            (atan2 (-(cos dec) * sin hour) (sin dec * cos lat - cos dec * cos hour * sin lat) * 180 / pi)
    }


type Season
    = Spring
    | Summer
    | Autumn
    | Winter


{-| Northern season, from one equinox or solstice to the next.
-}
season : Float -> Season
season civil =
    case floor (eclipticLongitude civil / 90) of
        0 ->
            Spring

        1 ->
            Summer

        2 ->
            Autumn

        _ ->
            Winter


{-| When, in `year`, the sun reaches an ecliptic longitude. `toLongitude` turns the instant's sun into the
frame the target is given in.
-}
reaches : (Float -> Float) -> Int -> Float -> Float
reaches toLongitude year target =
    let
        start =
            toFloat (Calendar.serial (Calendar.Date year 1 1))

        step t =
            t + Sky.wrap180 (target - toLongitude t) * 365.2422 / 360

        guess =
            start + Sky.wrap 360 (target - toLongitude start) * 365.2422 / 360
    in
    step (step (step guess))


{-| The March equinox, June solstice, September equinox or December solstice of `year`, as civil days.
-}
seasonStart : Int -> Season -> Float
seasonStart year s =
    reaches eclipticLongitude
        year
        (case s of
            Spring ->
                0

            Summer ->
                90

            Autumn ->
                180

            Winter ->
                270
        )


{-| The thirteen constellations the ecliptic crosses, each with the J2000 longitude where the sun enters
its IAU boundary.
-}
constellations : List ( String, Float )
constellations =
    [ ( "Aries", 28.69 )
    , ( "Taurus", 53.42 )
    , ( "Gemini", 90.15 )
    , ( "Cancer", 117.99 )
    , ( "Leo", 138.04 )
    , ( "Virgo", 173.86 )
    , ( "Libra", 217.82 )
    , ( "Scorpius", 241.05 )
    , ( "Ophiuchus", 247.64 )
    , ( "Sagittarius", 266.24 )
    , ( "Capricornus", 299.66 )
    , ( "Aquarius", 327.49 )
    , ( "Pisces", 351.66 )
    ]


{-| The sun's longitude referred to the equinox of J2000, where the boundaries are fixed.
-}
starLongitude : Float -> Float
starLongitude civil =
    Sky.wrap 360 (eclipticLongitude civil - 1.397 * Sky.centuries civil)


{-| The constellation the sun stands in.
-}
constellation : Float -> String
constellation civil =
    let
        lambda =
            starLongitude civil
    in
    List.foldl
        (\( name, from ) found ->
            if lambda >= from then
                name

            else
                found
        )
        "Pisces"
        constellations


{-| Each constellation with the civil time the sun enters it in `year`, in order of date.
-}
entries : Int -> List ( String, Float )
entries year =
    constellations
        |> List.map (\( name, from ) -> ( name, reaches starLongitude year from ))
        |> List.sortBy Tuple.second
