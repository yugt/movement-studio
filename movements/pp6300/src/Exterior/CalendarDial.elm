module Exterior.CalendarDial exposing (fits, parts, pose, studies)

{-| The calendar-side dial: four subdials, the year window, print and hands.
Places are those of `measurements/exterior.json` (EXT), written as that face is
seen and mirrored once into the model; heights are ours.
-}

import Cad.Solid exposing (Solid(..))
import Civil
import Display exposing (Hand(..))
import Exterior.Hands as Hands exposing (Blade(..))
import Exterior.Lettering as Lettering exposing (Tops(..))
import Exterior.Outline as Outline exposing (Point, polar)
import Exterior.Scales as Scales
import Kit exposing (span)
import Kit.Print as Print exposing (Mark(..))
import Layout exposing (Arbor, Span)
import Part exposing (Finish(..), Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State)


seen : String -> Part.Evidence
seen =
    Part.evidence Part.Photo "EXT"


white : Int
white =
    0x00F4F4EF


dialZ : Span
dialZ =
    Layout.outside.calendarDial


{-| The subdials stand a little proud of the dial.
-}
discZ : Span
discZ =
    span (dialZ.low - 0.06) dialZ.low


{-| A place as this face is seen, in the model.
-}
model : Point -> Point
model ( x, y ) =
    ( -x, y )


view : Arbor -> Point
view a =
    ( -a.x, a.y )


hourAxis : Point
hourAxis =
    view Layout.hours24


dayAxis : Point
dayAxis =
    view Layout.weekday


monthAxis : Point
monthAxis =
    view Layout.month


dateAxis : Point
dateAxis =
    view Layout.date


{-| The date ring is printed a little below its hand's arbor.
-}
dateRingCentre : Point
dateRingCentre =
    ( -0.07, -9.57 )


year : Layout.Spot
year =
    Layout.windows.year


window : Float -> Float -> List Point
window width height =
    Outline.rounded ( year.x, year.y + 0.04 ) width height 0.22


plate : Solid
plate =
    Kit.prism dialZ
        { outline = Outline.around ( 0, 0 ) 19.7 120
        , windows = [ window 5.05 1.74 ]
        , holes = List.map (\a -> ( ( a.x, a.y ), 0.65 )) [ Layout.hours24, Layout.weekday, Layout.month, Layout.date ]
        }


disc : Point -> Float -> Arbor -> Solid
disc centre radius arbor =
    let
        ( x, y ) =
            model centre
    in
    Kit.plate discZ ( x, y ) radius [ ( ( arbor.x, arbor.y ), 0.65 ) ]


ring : Point -> Float -> Float -> Mark
ring centre radius width =
    Arc { at = centre, radius = radius, from = 0, to = 2 * pi, width = width, ink = white }


line : Float -> List Point -> Mark
line width points =
    Line { points = points, width = width, ink = white }


dot : Point -> Float -> Mark
dot ( x, y ) size =
    line size [ ( x - size / 2, y ), ( x + size / 2, y ) ]


{-| Names and dots round a scale.
-}
scale : Point -> Float -> Float -> List Scales.Label -> List Mark
scale centre radius height =
    List.concatMap
        (\l ->
            if l.text == "" then
                [ dot (polar centre radius l.bearing) (0.23 * height) ]

            else
                Lettering.arc { centre = centre, radius = radius, bearing = l.bearing, height = height, tops = Lettering.tops l.bearing, ink = white } l.text
        )


hoursPrint : List Mark
hoursPrint =
    let
        minute i =
            let
                b =
                    6 * toFloat i
            in
            line
                (if modBy 5 i == 0 then
                    0.17

                 else
                    0.07
                )
                [ polar hourAxis 6.04 b, polar hourAxis 7.0 b ]
    in
    [ ring hourAxis 7.3 0.09, ring hourAxis 7.0 0.07, ring hourAxis 6.04 0.09, ring hourAxis 4.29 0.05 ]
        ++ List.map minute (List.range 0 59)
        ++ scale hourAxis 5.18 1.2 Scales.hour24
        ++ Lettering.arc { centre = hourAxis, radius = 3.55, bearing = 180, height = 0.7, tops = Inward, ink = white } "PATEK PHILIPPE GENEVE"


namesPrint : Point -> List Scales.Label -> List Mark
namesPrint centre labels =
    [ ring centre 6.05 0.08, ring centre 4.08 0.08 ] ++ scale centre 5.07 1.28 labels


datePrint : List Mark
datePrint =
    let
        cross =
            ( -0.07, -9.57 )

        ( x, y ) =
            cross

        number ( text, at ) =
            Lettering.word { at = at, up = 0, height = 1.25, width = Nothing, ink = white } text
    in
    [ ring dateRingCentre 6.8 0.08
    , ring dateRingCentre 4.72 0.08
    , line 0.09 [ ( x - 3.72, y ), ( x + 3.72, y ) ]
    , line 0.09 [ ( x, y - 3.74 ), ( x, y + 3.74 ) ]
    ]
        ++ scale dateRingCentre 5.78 1.4 Scales.date
        ++ List.concatMap number
            [ ( "1", ( 1.55, -7.374 ) ), ( "2", ( 1.509, -11.452 ) ), ( "3", ( -2.014, -11.442 ) ), ( "4", ( -2.002, -7.372 ) ) ]


swissPrint : List Mark
swissPrint =
    Lettering.word { at = ( -0.042, -17.239 ), up = 0, height = 0.6, width = Just 3.2, ink = white } "SWISS MADE"


{-| The two curved grooves beside the upper subdial.
-}
groovePrint : List Mark
groovePrint =
    let
        groove from to =
            Line { points = Outline.arcPoints ( 0, 0 ) 18.4 from to 16, width = 0.16, ink = 0x00152644 }
    in
    [ groove 302 340, groove 20 58 ]


subdial : { id : String, name : String, centre : Point, radius : Float, arbor : Arbor, marks : List Mark, note : String } -> Part
subdial o =
    Part.new { id = o.id, name = o.name, finish = Lacquer 0x0E38, evidence = seen o.note } (disc o.centre o.radius o.arbor)
        |> Part.printed (Print.mirrored o.marks)


subdials : List Part
subdials =
    [ subdial { id = "hours24-disc", name = "24-hour and minute subdial", centre = hourAxis, radius = 7.39, arbor = Layout.hours24, marks = hoursPrint, note = "radii, hour figures, minute strokes and lettering" }
    , subdial { id = "day-disc", name = "Day subdial", centre = dayAxis, radius = 6.16, arbor = Layout.weekday, marks = namesPrint dayAxis Scales.weekday, note = "radii and day names" }
    , subdial { id = "month-disc", name = "Month subdial", centre = monthAxis, radius = 6.17, arbor = Layout.month, marks = namesPrint monthAxis Scales.month, note = "radii and month names" }
    , subdial { id = "date-disc", name = "Date and leap year subdial", centre = dateRingCentre, radius = 6.89, arbor = Layout.date, marks = datePrint, note = "radii, date figures, cross and cycle figures" }
    ]


yearFrame : Part
yearFrame =
    Part.new { id = "year-frame", name = "Year window frame", finish = Nickel, evidence = seen "window and frame size; relief ours" }
        (Kit.prism (span (dialZ.low - 0.2) dialZ.low) { outline = window 5.81 2.59, windows = [ window 5.05 1.74 ], holes = [] })


dial : Part
dial =
    Part.new { id = "calendar-dial", name = "Calendar dial", finish = Lacquer 0x1650, evidence = seen "opening, year window and print; thickness and height ours" } plate
        |> Part.printed (Print.mirrored (swissPrint ++ groovePrint))



-- Hands


{-| A calendar-side hand: its blade at a depth below the dial, its pipe reaching
back to the dial's face.
-}
needle : { id : String, name : String, arbor : Arbor, depth : Float, boss : Float, pipe : Float, bore : Float } -> Blade -> Part
needle o blade =
    Part.new { id = o.id, name = o.name, finish = Nickel, evidence = seen "length and widths; thickness, height and pipe ours" }
        (Hands.hand { z = span (-o.depth - 0.1) -o.depth, foot = dialZ.high, boss = o.boss, pipe = o.pipe, bore = o.bore } (Hands.blade blade))
        |> Part.at (Pose.move o.arbor.x o.arbor.y 0)
        |> Part.on o.arbor.id
        |> Part.step "calendar-hands"


names : Blade
names =
    Blade [ ( 0, 0.8 ), ( 2.56, 0.7 ), ( 3.8, 0.54 ), ( 5.1, 0.08 ) ]


hands : List Part
hands =
    [ needle { id = "hour24-hand", name = "Hour hand, calendar side", arbor = Layout.hours24, depth = 0.45, boss = 0.75, pipe = 0.6, bore = 0.4 }
        (Blade [ ( 0, 0.7 ), ( 2.3, 0.38 ), ( 3, 0.7 ), ( 3.55, 0.98 ), ( 4.05, 0.7 ), ( 4.5, 0.32 ), ( 4.89, 0.1 ) ])
    , needle { id = "minute24-hand", name = "Minute hand, calendar side", arbor = Layout.hours24, depth = 0.65, boss = 0.6, pipe = 0.35, bore = 0.2 }
        (Blade [ ( 0, 0.7 ), ( 1.5, 0.42 ), ( 2.88, 0.46 ), ( 4.6, 0.56 ), ( 7.12, 0.1 ) ])
    , needle { id = "day-hand", name = "Day hand", arbor = Layout.weekday, depth = 0.45, boss = 0.75, pipe = 0.35, bore = 0.2 } names
    , needle { id = "month-hand", name = "Month hand", arbor = Layout.month, depth = 0.45, boss = 0.75, pipe = 0.35, bore = 0.2 } names
    , needle { id = "leap-hand", name = "Leap year hand", arbor = Layout.date, depth = 0.45, boss = 0.7, pipe = 0.6, bore = 0.4 }
        (Blade [ ( 0, 0.34 ), ( 2.2, 0.28 ) ])
    , needle { id = "calendar-date-hand", name = "Date hand, calendar side", arbor = Layout.date, depth = 0.65, boss = 0.55, pipe = 0.35, bore = 0.2 } names
    ]


parts : List Part
parts =
    hands ++ [ yearFrame ] ++ subdials ++ [ dial ]


turning : List ( String, Arbor, Display.Hand )
turning =
    [ ( "hour24-hand", Layout.hours24, Hour24 )
    , ( "minute24-hand", Layout.hours24, Minute24 )
    , ( "day-hand", Layout.weekday, Weekday )
    , ( "month-hand", Layout.month, Month )
    , ( "leap-hand", Layout.date, LeapYear )
    , ( "calendar-date-hand", Layout.date, DateCalendarSide )
    ]


{-| Seen from behind, clockwise on this face is counter-clockwise in the model.
-}
pose : State -> List ( String, Pose )
pose state =
    let
        values =
            Display.fromState state
    in
    List.map
        (\( id, arbor, hand ) -> ( id, Pose.turn ( arbor.x, arbor.y ) (degrees (Display.angle hand values)) ))
        turning


fits : List Fit
fits =
    []


studies : List Study
studies =
    let
        at ( y, m, d ) h =
            State.initial (Civil.seconds { year = y, month = m, day = d, hour = h, minute = 7 * h, second = 0 })
    in
    [ { name = "calendar dial hands"
      , states =
            List.indexedMap (\i date -> at date (modBy 24 (7 * i + 1)))
                [ ( 2026, 1, 1 ), ( 2026, 3, 31 ), ( 2027, 5, 11 ), ( 2027, 7, 20 ), ( 2027, 9, 26 ), ( 2027, 11, 6 ), ( 2028, 2, 29 ), ( 2028, 12, 24 ), ( 2029, 4, 15 ) ]
      }
    ]
