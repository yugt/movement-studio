module Sky.Map exposing
    ( discAngle
    , eclipticCircle
    , equatorRadius
    , horizonPoint
    , markerAngle
    , radius
    , siderealPerCivil
    , starPoint
    , untilMeridian
    , untilRise
    , yellowRadius
    )

{-| The sky disc of the back, and the star tracker.

Points are as seen from the back: x right, y up, origin on the chronograph axis, in units of the radius of
the red ring. Angles are counter-clockwise from +x. The projection and its numbers were fitted to the star
dots of a press picture (docs/SKY.md): polar equidistant, north celestial pole at the centre.

-}

import Sky exposing (latitude)


{-| Sidereal seconds in one civil second.
-}
siderealPerCivil : Float
siderealPerCivil =
    1.00273790935


equatorRadius : Float
equatorRadius =
    0.735


{-| Distance from the centre of a declination in degrees.
-}
radius : Float -> Float
radius dec =
    equatorRadius * (90 - dec) / 90


{-| Where the green marker stands, taken as the south meridian.
-}
markerAngle : Float
markerAngle =
    237


{-| Direction on the back of right ascension zero, in degrees. It grows by one turn a sidereal day.
-}
discAngle : Float -> Float
discAngle civil =
    Sky.wrap 360 (markerAngle + Sky.localSidereal civil)


polar : Float -> Float -> ( Float, Float )
polar r a =
    ( r * cos (degrees a), r * sin (degrees a) )


{-| A star or any point of the sky (degrees) on the disc turned to `disc`.
-}
starPoint : Float -> Float -> Float -> ( Float, Float )
starPoint disc ra dec =
    polar (radius dec) (disc - ra)


{-| The point of Geneva's horizon in the direction `azimuth` (from north through east). It does not turn
with the disc. Near the south it lies outside the red ring.
-}
horizonPoint : Float -> ( Float, Float )
horizonPoint azimuth =
    let
        a =
            degrees azimuth

        lat =
            degrees latitude

        dec =
            asin (cos lat * cos a) * 180 / pi

        hour =
            atan2 -(sin a) (-(cos a) * sin lat) * 180 / pi
    in
    polar (radius dec) (markerAngle + hour)


{-| The thin grey circle printed on the disc at `disc`, the ecliptic as the watch draws it: a true circle
set toward the winter solstice. The true ecliptic in this projection is `starPoint` of its points.
-}
eclipticCircle : Float -> { centre : ( Float, Float ), radius : Float }
eclipticCircle disc =
    { centre = polar 0.142 (disc - 270), radius = 0.681 }


{-| The yellow circle, concentric with the disc.
-}
yellowRadius : Float
yellowRadius =
    0.696


{-| Civil hours until the star of right ascension `ra` next crosses the meridian: what the chronograph
measures as the angle clockwise from the marker to the star, and the green triangle shows.
-}
untilMeridian : Float -> Float -> Float
untilMeridian civil ra =
    Sky.wrap 360 (ra - Sky.localSidereal civil) / 15 / siderealPerCivil


{-| Civil hours until the star is above Geneva's geometric horizon: 0 if it is up, `Nothing` if it never is.
-}
untilRise : Float -> Float -> Float -> Maybe Float
untilRise civil ra dec =
    let
        cosArc =
            -(tan (degrees latitude)) * tan (degrees dec)

        arc =
            acos (clamp -1 1 cosArc) * 180 / pi

        hour =
            Sky.wrap180 (Sky.localSidereal civil - ra)
    in
    if cosArc >= 1 then
        Nothing

    else if cosArc <= -1 || abs hour <= arc then
        Just 0

    else
        Just (Sky.wrap 360 (-arc - hour) / 15 / siderealPerCivil)
