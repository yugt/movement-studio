module Sky exposing (centuries, julian, latitude, localSidereal, longitude, utcOffset, wrap, wrap180)

{-| What every astronomical display shares: the reference city, the time scale and sidereal time.
Time is `civil`, days since 2000-01-01 00:00 in Geneva winter time (UTC+1). Angles are degrees.
Formulas and accuracy are in docs/SKY.md; no geometry of the watch is here.
-}


latitude : Float
latitude =
    46.204


{-| East positive.
-}
longitude : Float
longitude =
    6.143


utcOffset : Float
utcOffset =
    1


julian : Float -> Float
julian civil =
    2451544.5 + civil - utcOffset / 24


{-| Julian centuries from 2000-01-01 12:00.
-}
centuries : Float -> Float
centuries civil =
    (julian civil - 2451545) / 36525


{-| `x` brought into 0 up to `period`.
-}
wrap : Float -> Float -> Float
wrap period x =
    x - period * toFloat (floor (x / period))


{-| An angle brought into -180 up to 180.
-}
wrap180 : Float -> Float
wrap180 a =
    wrap 360 (a + 180) - 180


{-| Local mean sidereal time at Geneva, in degrees.
-}
localSidereal : Float -> Float
localSidereal civil =
    let
        t =
            centuries civil
    in
    wrap 360 (280.46061837 + 360.98564736629 * (julian civil - 2451545) + 0.000387933 * t * t + longitude)
