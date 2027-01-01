module Exterior.Front.Hands exposing (pieces)

{-| All hands of the civil face, modelled pointing to 12 with their axis at the origin, then set to `Model.rest`.
The central and second-zone hands are bored to sit on the pipes of Astro.Civil (`hourPipe`, `minutePipe`,
`zoneHourPipe`, `zoneMinutePipe`). The calendar hands and the needles carry their own pipes, which reach down to
the back of the dial (z 10.96) for the arbors of their modules and nest with 0.01 to 0.03 mm between them.
-}

import Astro.Calendar as Calendar
import Astro.Sun.Motion as Sun
import Cad.Solid exposing (Solid(..))
import Exterior.Front.Shape exposing (..)
import Gear exposing (Point)
import Layout
import Model exposing (Evidence(..), State)
import Show


whiteGold : Int
whiteGold =
    0x00D9DCE1


{-| A symmetric blade from (distance, half width) pairs, hub first.
-}
blade : List ( Float, Float ) -> List Point
blade profile =
    List.map (\( y, w ) -> ( w, y )) profile
        ++ List.map (\( y, w ) -> ( -w, y )) (List.reverse profile)


{-| A hand on its own pipe: blade and hub at height `z`, thick `t`, the pipe of radius `pipe` below, hole `bore`.
-}
hand : { z : Float, t : Float, hub : Float, pipe : Float, bore : Float } -> Solid -> List Solid -> Solid
hand h body more =
    Cut
        (Fuse
            (body
                :: rod ( 0, 0 ) h.z h.t h.hub 0
                :: rod ( 0, 0 ) Layout.dial.from (h.z - Layout.dial.from + 0.01) h.pipe 0
                :: more
            )
        )
        (if h.bore > 0 then
            [ rod ( 0, 0 ) Layout.dial.from 2 h.bore 0 ]

         else
            []
        )


{-| A hand without a pipe: its hub is bored for the pipe the module brings up.
-}
collet : { z : Float, t : Float, hub : Float, bore : Float } -> Solid -> Solid
collet h body =
    Cut (Fuse [ body, rod ( 0, 0 ) h.z h.t h.hub 0 ]) [ rod ( 0, 0 ) Layout.dial.from 2 h.bore 0 ]


faceted : Float -> Float -> Float -> List ( Float, Float ) -> Solid
faceted bevel z t profile =
    chamfered z t bevel (blade profile)


piece : Layout.Axis -> (State -> Float) -> String -> String -> Int -> Solid -> Piece
piece axis angle id name color =
    moving axis angle id name "Hands" 26 color Photo "length, width and shape measured; thickness inferred"


central : List Piece
central =
    [ piece ( 0, 0 ) Show.hour "hour-hand" "Hour hand" whiteGold <|
        collet { z = 11.66, t = 0.12, hub = 1.08, bore = 0.55 }
            (faceted 0.09 11.66 0.12 [ ( 0.7, 0.3 ), ( 1.9, 0.3 ), ( 2.5, 0.61 ), ( 9.2, 0.48 ), ( 10.96, 0.14 ) ])
    , piece ( 0, 0 ) Show.minute "minute-hand" "Minute hand" whiteGold <|
        collet { z = 11.9, t = 0.12, hub = 0.9, bore = 0.3 }
            (faceted 0.09 11.9 0.12 [ ( 0.6, 0.27 ), ( 1.95, 0.27 ), ( 2.55, 0.52 ), ( 14.6, 0.4 ), ( 16.06, 0.12 ) ])
    ]


zone : List Piece
zone =
    [ piece Layout.zoneAxis Show.zoneHour "zone-hour-hand" "Second zone hour hand" whiteGold <|
        collet { z = 11.25, t = 0.1, hub = 0.62, bore = 0.4 }
            (faceted 0.03 11.25 0.1 [ ( 0.45, 0.14 ), ( 1.5, 0.28 ), ( 3.46, 0.04 ) ])
    , piece Layout.zoneAxis Show.zoneMinute "zone-minute-hand" "Second zone minute hand" whiteGold <|
        collet { z = 11.4, t = 0.1, hub = 0.5, bore = 0.2 }
            (faceted 0.03 11.4 0.1 [ ( 0.3, 0.2 ), ( 4.73, 0.07 ) ])
    ]


{-| The date hand snakes out to a ring that circles the day's figure, open at its far side.
-}
serpent : Float -> Float -> Solid
serpent z t =
    let
        x y =
            0.3 * sin (2 * pi * (y - 0.6) / 1.35) * min 1 ((4.25 - y) / 0.5)

        side w =
            List.map (\i -> 0.35 + toFloat i * 3.94 / 60) (List.range 0 60)
                |> List.map (\y -> ( x y + w, y ))
    in
    prism z t (side 0.12 ++ List.reverse (side -0.12))


dateRing : Piece
dateRing =
    moving Layout.calendarAxis Calendar.dateAngle "date-ring" "Date hand's red ring" "Hands" 26 red Photo "size measured from the picture" <|
        prism 11.3 0.07 (sector ( 0, 5.03 ) 0.56 0.74 55 305)


calendar : List Piece
calendar =
    [ piece Layout.calendarAxis Calendar.dateAngle "date-hand" "Date hand, serpentine" whiteGold <|
        hand { z = 11.3, t = 0.07, hub = 0.55, pipe = 0.24, bore = 0 } (serpent 11.3 0.07) []
    , dateRing
    , piece Layout.calendarAxis Calendar.weekAngle "week-hand" "Week needle" 0x00D6DADF <|
        hand { z = 11.18, t = 0.06, hub = 0.4, pipe = 0.4, bore = 0.26 }
            (prism 11.18 0.06 (blade [ ( 0.3, 0.09 ), ( 4.5, 0.07 ) ]))
            []
    , moving Layout.calendarAxis Calendar.weekAngle "week-hand-tip" "Week needle's green tip" "Hands" 26 0x002E9E74 Photo "colour and length from the picture" <|
        prism 11.18 0.06 (blade [ ( 4.5, 0.11 ), ( 5.95, 0.08 ), ( 6.27, 0.01 ) ])
    ]


{-| The four gold needles come out from under the Earth, one above another on nested pipes.
-}
needle : (State -> Float) -> String -> String -> Float -> Float -> ( Float, Float ) -> Piece
needle angle id name length z ( pipe, bore ) =
    piece Layout.sunAxis angle id name 0x00E3C27E <|
        hand { z = z, t = 0.028, hub = pipe + 0.04, pipe = pipe, bore = bore }
            (prism z 0.028 (blade [ ( pipe, 0.14 ), ( length - 0.7, 0.11 ), ( length, 0.01 ) ]))
            []


sun : List Piece
sun =
    [ needle Sun.declination "declination-needle" "Declination needle" 4.12 11.175 ( 0.47, 0.39 )
    , needle Sun.height "height-needle" "Height needle" 6.17 11.215 ( 0.37, 0.3 )
    , needle Sun.culmination "culmination-needle" "Culmination needle" 6.11 11.255 ( 0.28, 0.21 )
    , needle Sun.equation "equation-needle" "Equation of time needle" 4.08 11.295 ( 0.19, 0.12 )
    ]


pieces : List Piece
pieces =
    central ++ zone ++ calendar ++ sun
