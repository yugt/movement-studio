module Exterior.Front.Dial exposing (encode, pieces)

{-| The dial plate, its four recessed counters with their apertures, flange and applied pieces.
Outlines of the apertures and markers are measured (measurements/exterior.json).
-}

import Astro.Sun.Motion as Motion
import Astro.Sun.Plan as Plan
import Cad.Solid exposing (Solid(..))
import Exterior.Front.Shape exposing (..)
import Exterior.Front.Sun as Sun
import Gear exposing (Point)
import Json.Encode as E
import Layout
import Model exposing (Evidence(..))


radius : Float
radius =
    17.2


{-| The counters' floor, 0.2 below the dial.
-}
floor_ : Float
floor_ =
    11.16


tool : List Point -> Solid
tool =
    prism 10.9 0.6


opening : Point -> Float -> Solid
opening centre r =
    rod centre 10.9 0.6 r 0


{-| A counter's floor plate, cut by its apertures.
-}
counter : String -> String -> Point -> Float -> List Solid -> Piece
counter id name centre r holes =
    still id name "Dial" 23 0x001B1C20 Photo "outline measured on the press front picture" <|
        -- nothing past the dial's edge, where the sun ring's lugs travel round
        Cut (rod centre Layout.dial.from (floor_ - Layout.dial.from) r 0) (rod ( 0, 0 ) 10.9 0.6 19 (Plan.sunLugs.inner - 0.02) :: holes)


calendarRadius : Float
calendarRadius =
    6.88


zoneRadius : Float
zoneRadius =
    5.67


moonRadius : Float
moonRadius =
    5.74


sunRadius : Float
sunRadius =
    7.31


{-| Year, day of the week and month, in the calendar counter.
-}
calendarWindows : List (List Point)
calendarWindows =
    [ box ( 0.03, 13.7 ) 2.54 1.05
    , box ( -2.69, 10.31 ) 2.65 1.4
    , box ( 2.74, 10.29 ) 2.66 1.38
    ]


leapWindow : List Point
leapWindow =
    box ( 8.79, 10.29 ) 0.9 0.58


weekdayWindow : List Point
weekdayWindow =
    Gear.circle ( -8.87, 10.26 ) 0.62 48


{-| Between two arcs: the outer about the moon axis, the inner about a point 0.7 higher.
-}
tideWindow : List Point
tideWindow =
    [ ( -12.28, -3.12 )
    , ( -13.66, -4.2 )
    , ( -12.6, -5.05 )
    , ( -11.7, -5.6 )
    , ( -10.88, -5.93 )
    , ( -9.85, -6.27 )
    , ( -8.86, -6.39 )
    , ( -7.53, -6.24 )
    , ( -7.93, -4.39 )
    , ( -8.86, -4.5 )
    , ( -10.17, -4.33 )
    , ( -11.3, -3.94 )
    ]


cityWindow : List Point
cityWindow =
    [ ( 7.56, -4.48 )
    , ( 8.6, -4.33 )
    , ( 9.75, -4.0 )
    , ( 10.95, -3.6 )
    , ( 12.16, -2.98 )
    , ( 13.57, -4.12 )
    , ( 12.75, -4.98 )
    , ( 11.85, -5.55 )
    , ( 10.9, -6.0 )
    , ( 9.88, -6.28 )
    , ( 8.7, -6.42 )
    , ( 7.48, -6.31 )
    ]


{-| The upper half of the inner circle, above the two round shutters and the hub between them.
-}
moonWindow : List Point
moonWindow =
    let
        ( mx, my ) =
            Layout.moonAxis

        hump c r x =
            if abs (x - c) < r then
                sqrt (r * r - (x - c) ^ 2)

            else
                0

        lower x =
            maximum [ hump -2.45 1.74 x, hump 2.5 1.73 x, hump 0 0.75 x ] + 0.02

        maximum =
            List.foldl max 0

        outer =
            4.36

        steps =
            List.map (\i -> 4.3 - toFloat i * 8.6 / 86) (List.range 0 86)
    in
    List.map (\b -> at Layout.moonAxis outer b) (List.map (\i -> -80 + 5 * toFloat i) (List.range 0 32))
        ++ List.map (\x -> ( mx + x, my + lower x )) steps


zodiacWindow : List Point
zodiacWindow =
    sector Layout.sunAxis 2.58 5.85 137 223


dial : Piece
dial =
    let
        open axis r =
            opening axis (r + 0.005)
    in
    still "dial" "Dial, black sunray" "Dial" 22 0x002E2F33 Photo "outline and apertures from the press front picture" <|
        Cut (rod ( 0, 0 ) Layout.dial.from (plateTop - Layout.dial.from) radius 0.8)
            [ open Layout.calendarAxis calendarRadius
            , open Layout.zoneAxis zoneRadius
            , open Layout.moonAxis moonRadius
            , open Layout.sunAxis sunRadius
            , tool tideWindow
            , tool cityWindow
            , tool weekdayWindow
            , tool leapWindow
            ]


counters : List Piece
counters =
    [ counter "calendar-counter" "Perpetual calendar counter" Layout.calendarAxis calendarRadius <|
        opening Layout.calendarAxis 0.5
            :: List.map tool calendarWindows
    , counter "zone-counter" "Second time zone counter" Layout.zoneAxis zoneRadius [ opening Layout.zoneAxis 0.45, tool cityWindow ]
    , counter "moon-counter" "Moon counter with aperture shutters" Layout.moonAxis moonRadius [ tool moonWindow, tool tideWindow ]
    , counter "sun-counter" "Solar counter" Layout.sunAxis sunRadius [ opening Layout.sunAxis 0.52, tool zodiacWindow ]
    ]


{-| Clear of the sun ring's lugs, which run beside the dial.
-}
flangeBore : Float
flangeBore =
    Plan.sunLugs.outer + 0.005


{-| An arc slot through the lip for each lug that only swings.
-}
lugSlots : List Solid
lugSlots =
    let
        slot lug shown half =
            let
                rest =
                    shown Model.rest + lug.bearing
            in
            prism 10.9 0.2 (sector ( 0, 0 ) (lug.radius - half) (lug.radius + half) (rest + lug.least - 1) (rest + lug.most + 1))
    in
    [ slot Plan.lugs.sunrise Motion.sunrise 0.15
    , slot Plan.lugs.sunset Motion.sunset 0.15
    , slot Plan.lugs.dayLength Motion.dayLength 0.035
    ]


{-| Crystal edge radius 19.7; the upper face carries the minute track.
-}
flange : Piece
flange =
    still "flange" "Flange with minute track" "Dial" 20 0x0026272B Photo "radii measured; section inferred" <|
        -- The calendar and solar counters reach over its thin inner lip, which the lugs of the sun rings pass through.
        (\lip -> Cut lip ([ opening Layout.calendarAxis calendarRadius, opening Layout.sunAxis sunRadius ] ++ lugSlots ++ Sun.dayRingEars))
        <|
            Revolve
                { profile =
                    [ ( flangeBore, 0 )
                    , ( 19.7, 0 )
                    , ( 19.7, 0.72 )
                    , ( 18.82, 0.72 )
                    , ( 18.82, 0.04 )
                    , ( flangeBore, 0.04 )
                    ]
                , x = 0
                , y = 0
                , z = Layout.dial.from
                }


{-| Bearing, inner and outer radius, width.
-}
markers : List ( Float, ( Float, Float ), Float )
markers =
    [ ( 30, ( 13.99, 17.11 ), 0.66 )
    , ( 60, ( 14.1, 17.05 ), 0.66 )
    , ( 90, ( 14.81, 15.74 ), 0.79 )
    , ( 120, ( 13.99, 15.6 ), 0.79 )
    , ( 150, ( 14.71, 17.31 ), 0.66 )
    , ( 210, ( 14.6, 17.18 ), 0.66 )
    , ( 240, ( 14.08, 17.09 ), 0.66 )
    , ( 270, ( 14.84, 15.76 ), 0.79 )
    , ( 300, ( 14.26, 15.81 ), 0.79 )
    , ( 330, ( 13.94, 17.29 ), 0.66 )
    ]


marker : ( Float, ( Float, Float ), Float ) -> Piece
marker ( bearing, ( inner, outer ), width ) =
    let
        corner r side =
            let
                ( x, y ) =
                    at ( 0, 0 ) r bearing

                ( dx, dy ) =
                    at ( 0, 0 ) (side * width / 2) (bearing + 90)
            in
            ( x + dx, y + dy )

        name =
            String.fromInt (round bearing // 30)
    in
    still ("marker-" ++ name) ("Applied marker at " ++ name) "Dial" 24 0x00DADDE2 Photo "position and size measured" <|
        chamfered plateTop 0.26 0.17 [ corner inner -1, corner outer -1, corner outer 1, corner inner 1 ]


{-| Four splayed arms with notched ends.
-}
maltese : Point -> Float -> List Point
maltese centre size =
    let
        arm i =
            let
                b =
                    90 * toFloat i
            in
            [ at centre (size * 0.12) (b - 45)
            , at centre (size * 0.54) (b - 22)
            , at centre (size * 0.36) b
            , at centre (size * 0.54) (b + 22)
            ]
    in
    List.concatMap arm (List.range 0 3)


emblem : Piece
emblem =
    still "maltese-cross" "Maltese cross, applied" "Dial" 24 0x00DADDE2 Photo "position measured, size from the picture" <|
        chamfered floor_ 0.14 0.04 (maltese ( -8.85, -0.36 ) 1.3)


{-| For the prints: the counters' radii and every aperture's outline.
-}
encode : E.Value
encode =
    let
        outline =
            E.list (\( x, y ) -> E.list E.float [ x, y ])

        circle ( x, y ) r =
            E.list E.float [ x, y, r ]
    in
    E.object
        [ ( "radius", E.float radius )
        , ( "counters"
          , E.object
                [ ( "calendar", circle Layout.calendarAxis calendarRadius )
                , ( "zone", circle Layout.zoneAxis zoneRadius )
                , ( "moon", circle Layout.moonAxis moonRadius )
                , ( "sun", circle Layout.sunAxis sunRadius )
                ]
          )
        , ( "windows"
          , E.object
                [ ( "year", outline (box ( 0.03, 13.7 ) 2.54 1.05) )
                , ( "day", outline (box ( -2.69, 10.31 ) 2.65 1.4) )
                , ( "month", outline (box ( 2.74, 10.29 ) 2.66 1.38) )
                , ( "leap", outline leapWindow )
                , ( "weekday", outline weekdayWindow )
                , ( "tide", outline tideWindow )
                , ( "city", outline cityWindow )
                , ( "moon", outline moonWindow )
                , ( "zodiac", outline zodiacWindow )
                ]
          )
        ]


pieces : List Piece
pieces =
    dial :: flange :: emblem :: counters ++ List.map marker markers
