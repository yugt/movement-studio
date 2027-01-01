module Sky.World exposing (cities, cityHours)

{-| The world time disc: 24 places with their winter offsets from UTC, in hours.
Only GEO, AZOR, LOND, GENEVA and ATHI are read in the press pictures; the others are the usual world-time
list and are inferred.
-}

import Sky


cities : List ( String, Int )
cities =
    [ ( "LOND", 0 )
    , ( "GENEVA", 1 )
    , ( "ATHI", 2 )
    , ( "MOSC", 3 )
    , ( "DUBAI", 4 )
    , ( "KARACHI", 5 )
    , ( "DHAKA", 6 )
    , ( "BANGKOK", 7 )
    , ( "H.KONG", 8 )
    , ( "TOKYO", 9 )
    , ( "SYDNEY", 10 )
    , ( "NOUMEA", 11 )
    , ( "AUCKLAND", 12 )
    , ( "SAMOA", -11 )
    , ( "HAWAII", -10 )
    , ( "ANCHOR", -9 )
    , ( "L.ANG", -8 )
    , ( "DENVER", -7 )
    , ( "CHICAGO", -6 )
    , ( "N.YORK", -5 )
    , ( "CARACAS", -4 )
    , ( "RIO", -3 )
    , ( "S.GEO", -2 )
    , ( "AZOR", -1 )
    ]


{-| Hours of the day, 0 up to 24, at a place `offset` hours from UTC.
-}
cityHours : Float -> Int -> Float
cityHours civil offset =
    Sky.wrap 24 (civil * 24 + toFloat offset - Sky.utcOffset)
