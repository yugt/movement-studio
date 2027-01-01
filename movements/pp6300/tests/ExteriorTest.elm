module ExteriorTest exposing (suite)

{-| What the hands read against what is printed under them, the print of the
calendar side as its reader sees it, and the order of the reversal.
-}

import Civil
import Display exposing (Hand(..))
import Expect
import Exterior.Arbors as Arbors
import Exterior.CalendarDial as CalendarDial
import Exterior.Case as Case
import Exterior.Lettering as Lettering exposing (Tops(..))
import Exterior.Lugs as Lugs
import Exterior.Scales as Scales
import Exterior.TimeDial as TimeDial
import Kit.Print exposing (Face(..), Mark(..))
import Layout
import Pose
import State exposing (Crown(..), State, StrikeMode(..))
import Test exposing (Test, describe, test)


at : Int -> Int -> Int -> Int -> Int -> State
at year month day hour minute =
    State.initial (Civil.seconds { year = year, month = month, day = day, hour = hour, minute = minute, second = 0 })


{-| What the hand points at.
-}
reads : Hand -> List Scales.Label -> State -> String
reads hand scale state =
    Scales.nearest scale (Display.angle hand (Display.fromState state))


calendar : State -> ( ( String, String ), ( String, String ) )
calendar state =
    ( ( reads Weekday Scales.weekday state, reads Month Scales.month state )
    , ( reads DateCalendarSide Scales.date state, reads DateTimeSide Scales.date state )
    )


quadrant : State -> Int
quadrant state =
    1 + floor (Display.angle LeapYear (Display.fromState state) / 90)


{-| Days from 2024 through 2031, as states at noon.
-}
days : List State
days =
    let
        first =
            Civil.days (Civil.Date 2024 1 1)
    in
    List.map (\d -> State.initial (toFloat (first + d) * 86400 + 43200)) (List.range 0 2921)


weekdays : List String
weekdays =
    [ "LUN", "MAR", "MER", "JEU", "VEN", "SAM", "DIM" ]


months : List String
months =
    [ "JAN", "", "MAR", "", "MAI", "", "JUI", "", "SEP", "", "NOV", "" ]


nth : Int -> List String -> String
nth i list =
    List.drop i list |> List.head |> Maybe.withDefault "?"


misread : (State -> ( ( String, String ), ( String, String ) )) -> List State -> List State
misread reading =
    List.filter
        (\state ->
            let
                d =
                    State.date state

                date =
                    if modBy 2 d.day == 1 then
                        String.fromInt d.day

                    else
                        ""

                weekday =
                    nth (Civil.weekday (Civil.days d)) weekdays
            in
            reading state /= ( ( weekday, nth (d.month - 1) months ), ( date, date ) )
        )


{-| The lettering of a calendar-side part, as that side's reader sees it: the
model's x the other way round.
-}
seen : String -> List (List ( Float, Float ))
seen id =
    CalendarDial.parts
        |> List.filter (\p -> p.id == id)
        |> List.concatMap .print
        |> List.filter (\p -> p.face == CalendarFace)
        |> List.concatMap .marks
        |> lines
        |> List.map (List.map (Tuple.mapFirst negate))


lines : List Mark -> List (List ( Float, Float ))
lines =
    List.filterMap
        (\mark ->
            case mark of
                Line l ->
                    Just l.points

                _ ->
                    Nothing
        )


{-| Every stroke of a layout as read is among the strokes printed.
-}
readsAs : List (List ( Float, Float )) -> List Mark -> Bool
readsAs printed wanted =
    let
        same a b =
            List.length a
                == List.length b
                && List.all identity (List.map2 (\( x, y ) ( u, v ) -> abs (x - u) < 1.0e-6 && abs (y - v) < 1.0e-6) a b)
    in
    List.all (\w -> List.any (same w) printed) (lines wanted)


names : ( Float, Float ) -> Float -> String -> List Mark
names centre bearing =
    Lettering.arc { centre = centre, radius = 5.07, bearing = bearing, height = 1.28, tops = Lettering.tops bearing, ink = 0x00F4F4EF }


view : Layout.Arbor -> ( Float, Float )
view a =
    ( -a.x, a.y )


{-| Where a point straight up from a pivot goes under a part's pose, as a
bearing seen by that face's reader.
-}
pointing : Float -> List ( String, Pose.Pose ) -> String -> Layout.Arbor -> Float
pointing mirror poses id arbor =
    case List.filter (\( i, _ ) -> i == id) poses of
        [ ( _, pose ) ] ->
            let
                ( x, y, _ ) =
                    Pose.apply pose ( arbor.x, arbor.y + 1, 0 )

                b =
                    atan2 (mirror * (x - arbor.x)) (y - arbor.y) * 180 / pi
            in
            if b < 0 then
                b + 360

            else
                b

        _ ->
            -1


{-| Moments of the turn where the case is on its way with a pin still in.
-}
latchedWhileMoving : (Float -> Float) -> List Float
latchedWhileMoving swing =
    List.map (\i -> toFloat i / 200) (List.range 0 200)
        |> List.filter (\t -> swing t > 0 && swing t < 1 && Lugs.retraction t < 1)


suite : Test
suite =
    describe "Dials and case"
        [ test "Tuesday 10 March 2026 reads MAR for mardi and MAR for March" <|
            \_ ->
                calendar (at 2026 3 10 12 0)
                    |> Expect.equal ( ( "MAR", "MAR" ), ( "", "" ) )
        , test "29 February 2028: Tuesday, the dot of February, 29, in the leap quadrant" <|
            \_ ->
                ( calendar (at 2028 2 29 12 0), quadrant (at 2028 2 29 12 0) )
                    |> Expect.equal ( ( ( "MAR", "" ), ( "29", "29" ) ), 4 )
        , test "every day of eight years reads its weekday, month and date" <|
            \_ -> misread calendar days |> List.length |> Expect.equal 0
        , test "a calendar a day behind is caught" <|
            \_ ->
                misread (\s -> calendar { s | seconds = s.seconds - 86400 }) days
                    |> List.length
                    |> Expect.greaterThan 2000
        , test "the leap hand stays in its year's quadrant" <|
            \_ ->
                List.filter (\s -> quadrant s /= modBy 4 ((State.date s).year - 1) + 1) days
                    |> List.length
                    |> Expect.equal 0
        , test "24-hour hands read the hour, 24 at midnight" <|
            \_ ->
                ( reads Hour24 Scales.hour24 (at 2026 1 1 10 0)
                , reads Hour24 Scales.hour24 (at 2026 1 1 0 0)
                , reads AlarmSetting24 Scales.alarm24 (State.initial 0 |> (\s -> { s | alarm = { armed = True, minutes = 18 * 60 } }))
                )
                    |> Expect.equal ( "10", "24", "18" )
        , test "the strike mode and crown hands point at their letters" <|
            \_ ->
                let
                    start =
                        State.initial 0

                    mode m =
                        reads StrikeModeHand Scales.strikeMode { start | mode = m }

                    crown c =
                        reads CrownPositionHand Scales.crownPosition { start | crown = c }
                in
                ( List.map mode [ Silent, Grande, Petite ], List.map crown [ Winding, AlarmSetting, HandSetting ] )
                    |> Expect.equal ( [ "S", "G", "P" ], [ "R", "A", "H" ] )
        , test "the second zone hand leads the hour hand by 30 degrees an hour" <|
            \_ ->
                let
                    v =
                        Display.fromState (at 2026 1 1 10 0 |> (\s -> { s | zoneHours = 3 }))
                in
                Display.angle SecondZone v - Display.angle Hour v |> Expect.within (Expect.Absolute 1.0e-9) 90
        , test "reserve hands: up is full, on both sides" <|
            \_ ->
                let
                    v =
                        Display.fromState (State.initial 0 |> (\s -> { s | reserve = { going = 1, strike = 1 } }))
                in
                ( Display.angle GoingReserve v, Display.angle StrikeReserve v )
                    |> Expect.equal ( 7.5, 352.5 )
        , test "the posed hands point where Display says, on either face" <|
            \_ ->
                let
                    state =
                        at 2026 5 20 15 40

                    v =
                        Display.fromState state

                    time =
                        pointing 1 (TimeDial.pose state)

                    cal =
                        pointing -1 (CalendarDial.pose state)

                    off found hand =
                        let
                            d =
                                found - Display.angle hand v
                        in
                        abs (d - 360 * toFloat (round (d / 360))) > 1.0e-6
                in
                [ off (time "hour-hand" Layout.centre) Hour
                , off (time "date-hand" Arbors.timeDate) DateTimeSide
                , off (time "alarm-hand" Arbors.alarmDial) AlarmSetting24
                , off (cal "day-hand" Layout.weekday) Weekday
                , off (cal "month-hand" Layout.month) Month
                , off (cal "hour24-hand" Layout.hours24) Hour24
                ]
                    |> Expect.equal (List.repeat 6 False)
        , test "the named arbors are the layout's" <|
            \_ ->
                [ Arbors.alarmDial, Arbors.timeDate, Arbors.goingReserve, Arbors.strikeReserve, Arbors.strikeMode, Arbors.crownPosition ]
                    |> List.filter ((==) Layout.centre)
                    |> Expect.equal []
        , test "the calendar side's names read the right way round from behind" <|
            \_ ->
                ( readsAs (seen "month-disc") (names (view Layout.month) 0 "JAN")
                , readsAs (seen "day-disc") (names (view Layout.weekday) (360 / 7) "MAR")
                )
                    |> Expect.equal ( True, True )
        , test "a name printed without mirroring is caught" <|
            \_ ->
                readsAs (List.map (List.map (Tuple.mapFirst negate)) (seen "month-disc")) (names (view Layout.month) 0 "JAN")
                    |> Expect.equal False
        , test "the pins are out before the case moves and until it has arrived" <|
            \_ -> latchedWhileMoving Lugs.swing |> Expect.equal []
        , test "a case that moves at once is caught" <|
            \_ -> latchedWhileMoving identity |> Expect.notEqual []
        , test "at either side up the lugs are latched" <|
            \_ ->
                ( ( Lugs.retraction 0, Lugs.retraction 1 ), ( Lugs.swing 0, Lugs.swing 1 ) )
                    |> Expect.equal ( ( 0, 0 ), ( 0, 1 ) )
        , test "the crown stands out in steps and the slide follows the mode" <|
            \_ ->
                let
                    start =
                        State.initial 0

                    moved id s =
                        List.filter (\( i, _ ) -> i == id) (Case.pose s)
                            |> List.map (\( _, p ) -> ( p.x, p.y ))
                in
                ( moved "crown" { start | crown = HandSetting }, moved "slide" { start | mode = Silent } )
                    |> Expect.equal ( [ ( 1.4, 0 ) ], [ ( 0, -2.3 ) ] )
        ]
