module Sky.Moon exposing (age, lunation, mechanicalAge, newMoon, springness, trainLunation)

{-| The moon and the tides. New moons after Meeus, Astronomical Algorithms, chapter 49.
-}

import Sky


meanLunation : Float
meanLunation =
    29.530588861


{-| Mean length of the month in a 122-year moon train, 945/32 days: one day too much in 122 years.
-}
trainLunation : Float
trainLunation =
    29.53125


{-| Julian day of the mean new moon number `k`; number 0 fell on 2000-01-06.
-}
meanNewMoon : Int -> Float
meanNewMoon k =
    let
        t =
            toFloat k / 1236.85
    in
    2451550.09766 + meanLunation * toFloat k + 0.00015437 * t * t - 0.00000015 * t * t * t


{-| Civil time of the true new moon number `k`.
-}
newMoon : Int -> Float
newMoon k =
    let
        n =
            toFloat k

        t =
            n / 1236.85

        e =
            1 - 0.002516 * t - 0.0000074 * t * t

        m =
            degrees (2.5534 + 29.1053567 * n - 0.0000014 * t * t)

        mm =
            degrees (201.5643 + 385.81693528 * n + 0.0107582 * t * t)

        f =
            degrees (160.7108 + 390.67050284 * n - 0.0016118 * t * t)

        node =
            degrees (124.7746 - 1.56375588 * n + 0.0020672 * t * t)

        correction =
            List.sum
                [ -0.4072 * sin mm
                , 0.17241 * e * sin m
                , 0.01608 * sin (2 * mm)
                , 0.01039 * sin (2 * f)
                , 0.00739 * e * sin (mm - m)
                , -0.00514 * e * sin (mm + m)
                , 0.00208 * e * e * sin (2 * m)
                , -0.00111 * sin (mm - 2 * f)
                , -0.00057 * sin (mm + 2 * f)
                , 0.00056 * e * sin (2 * mm + m)
                , -0.00042 * sin (3 * mm)
                , 0.00042 * e * sin (m + 2 * f)
                , 0.00038 * e * sin (m - 2 * f)
                , -0.00024 * e * sin (2 * mm - m)
                , -0.00017 * sin node
                , -0.00007 * sin (mm + 2 * m)
                ]
    in
    meanNewMoon k + correction - Sky.julian 0


{-| Number of the last true new moon at or before `civil`.
-}
last : Float -> Int
last civil =
    let
        k =
            floor ((Sky.julian civil - meanNewMoon 0) / meanLunation)
    in
    if newMoon (k + 1) <= civil then
        k + 1

    else if newMoon k > civil then
        k - 1

    else
        k


{-| Days since the true new moon. A true month lasts 29.27 to 29.84 days.
-}
age : Float -> Float
age civil =
    civil - newMoon (last civil)


{-| Length in days of the true month `civil` falls in.
-}
lunation : Float -> Float
lunation civil =
    let
        k =
            last civil
    in
    newMoon (k + 1) - newMoon k


{-| The age the watch shows: a uniform month of `trainLunation` days, set to the mean moon of the new moon
of 2025-08-23, shortly before the date of the press pictures.
-}
mechanicalAge : Float -> Float
mechanicalAge civil =
    Sky.wrap trainLunation (civil - (meanNewMoon 317 - Sky.julian 0))


{-| The tide indicator: 1 at spring tides (new and full moon), 0 at neap tides (the quarters).
It is the moon's phase alone, as a wheel on the moon train would give it: the sea's lag of a day or two and
the distance of the moon are left out.
-}
springness : Float -> Float
springness moonAge =
    (1 + cos (4 * pi * moonAge / trainLunation)) / 2
