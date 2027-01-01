module Show exposing (..)

{-| What every display shows, as an angle in degrees clockwise from 12 in the view of its own face. This is the
reference: hands and discs are posed from it, and a mechanism that drives one must arrive at the same angle.
The scales are those measured in measurements/exterior.json.
-}

import Base.Chrono.Logic
import Model exposing (State)
import Sky.Calendar as Calendar
import Sky.Map
import Sky.Moon
import Sky.Sun


{-| Rotation about z for a part modelled pointing to 12, on the civil face.
-}
front : Float -> Float
front degrees_ =
    -(degrees degrees_)


{-| The same for a part of the back face, seen from the back.
-}
back : Float -> Float
back degrees_ =
    degrees degrees_


day : State -> Int
day s =
    floor s.civil


hours : State -> Float
hours s =
    24 * (s.civil - toFloat (floor s.civil))



-- Civil face


hour : State -> Float
hour s =
    30 * hours s


minute : State -> Float
minute s =
    360 * hours s


{-| 24 hours to a turn, 24 at 12 o'clock.
-}
zoneHour : State -> Float
zoneHour s =
    15 * (hours s + s.zone)


zoneMinute : State -> Float
zoneMinute s =
    360 * (hours s + s.zone)


{-| City disc: the city whose time the second zone shows stands at the index, the reference city at zone 0. Read at the
bottom of the disc, the cities run eastwards to the right, so the disc turns clockwise for a zone further east.
-}
city : State -> Float
city s =
    15 * s.zone


{-| 31 at 12 o'clock.
-}
date : State -> Float
date s =
    360 / 31 * toFloat (Calendar.date (day s)).day


{-| 52 at 12 o'clock.
-}
week : State -> Float
week s =
    360 / 52 * toFloat (Calendar.isoWeek (day s)).week


{-| The dial counts mean minus sun time: plus when the sun is late.
-}
equation : State -> Float
equation s =
    324 - 6 * Sky.Sun.equationOfTime s.civil


{-| 12:30 at the bottom, a degree for ten seconds.
-}
culmination : State -> Float
culmination s =
    6 * (60 * (Sky.Sun.culmination s.civil - 12))


{-| The angle is the noon height itself.
-}
height : State -> Float
height s =
    Sky.Sun.noonHeight s.civil


{-| From 3 o'clock, north declination downwards.
-}
declination : State -> Float
declination s =
    90 + Sky.Sun.declination s.civil


{-| A day round the dial with noon at 12: the sun marker, sunrise and sunset.
-}
sunPosition : State -> Float
sunPosition s =
    15 * (hours s - 12)


sunrise : State -> Float
sunrise s =
    15 * (Sky.Sun.sunrise s.civil - 12)


sunset : State -> Float
sunset s =
    15 * (Sky.Sun.sunset s.civil - 12)


dayLength : State -> Float
dayLength s =
    332 + 15 * (Sky.Sun.dayLength s.civil - 9)


{-| Age 0 at 9 o'clock, 29 1/2 at 3, over the top. The disc carries two moons half a turn apart.
-}
moon : State -> Float
moon s =
    270 + 360 / 59.0625 * Sky.Moon.mechanicalAge s.civil


{-| Zodiac and season disc, one turn a year, from the March equinox.
-}
zodiac : State -> Float
zodiac s =
    Sky.Sun.eclipticLongitude s.civil



-- Back face


sky : State -> Float
sky s =
    Sky.Map.discAngle s.civil


chrono : State -> Float
chrono s =
    6 * s.chrono


{-| The split hand lies over the chronograph hand until it is held. It is the green one. Released, it flies back
the shorter way, as its heart cam takes it.
-}
split : State -> Float
split s =
    case s.split of
        Just held ->
            6 * held

        Nothing ->
            chrono s - flyBack s


{-| The time the released split hand takes to fly back.
-}
flyBackSeconds : Float
flyBackSeconds =
    0.15


{-| How far the released split hand still trails the chronograph hand.
-}
flyBack : State -> Float
flyBack s =
    case s.press |> Maybe.andThen (\p -> Maybe.map (Tuple.pair p.seconds) p.released) of
        Just ( seconds, held ) ->
            let
                behind =
                    chrono s - 6 * held
            in
            (behind - 360 * toFloat (round (behind / 360))) * max 0 (1 - seconds / flyBackSeconds)

        Nothing ->
            0


{-| The minute counter steps during the last second of each minute.
-}
counter : State -> Float
counter s =
    Base.Chrono.Logic.counterDegrees s.chrono


{-| The figures 0 to 24 of the star counter ride on the split hand and the triangle on the chronograph hand, both
opposite the tip. Measured: 158.8 and 204.2 against hands at 338.8 and 24.2. The angle between the hands is then a
number of hours, 15 degrees each.
-}
starFigures : State -> Float
starFigures s =
    split s + 180


starTriangle : State -> Float
starTriangle s =
    chrono s + 180


starHours : State -> Float
starHours s =
    let
        h =
            (split s - chrono s) / 15
    in
    h - 24 * toFloat (floor (h / 24))


{-| Where green ends and red begins: full at 265, empty at 85, through the bottom.
-}
reserve : State -> Float
reserve s =
    85 + 180 * s.reserve
