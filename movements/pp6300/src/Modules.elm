module Modules exposing (Entry, fits, hidden, parts, pose, studies)

{-| The one list of modules. Every module has a file already: add parts, poses,
fits and studies there, and nothing here changes.

`Frame.Arrange` puts them in the order of disassembly. The three lists are kept apart so that
the page, which asks only for poses, does not build any geometry.

-}

import Alarm
import Calendar
import DateRepeater
import Exterior.CalendarDial
import Exterior.Case
import Exterior.TimeDial
import Frame
import Frame.Arrange as Arrange
import Going
import Keyless
import Part exposing (Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State)
import Strike
import Year


type alias Entry =
    { part : Part, group : String }


parts : List Entry
parts =
    Arrange.arrange assembled


assembled : List Entry
assembled =
    List.concatMap
        (\( name, list ) ->
            List.map
                (\part ->
                    Entry part
                        (if part.group == "" then
                            name

                         else
                            part.group
                        )
                )
                list
        )
        [ ( "Case", Exterior.Case.parts )
        , ( "Time dial", Exterior.TimeDial.parts )
        , ( "Calendar dial", Exterior.CalendarDial.parts )
        , ( "Year", Year.parts )
        , ( "Calendar", Calendar.parts )
        , ( "Date repeater", DateRepeater.parts )
        , ( "Alarm", Alarm.parts )
        , ( "Strike", Strike.parts )
        , ( "Keyless", Keyless.parts )
        , ( "Going", Going.parts )
        , ( "Frame", Frame.parts )
        ]


{-| Parts that a state does not show, such as the other states of a spring.
-}
hidden : State -> List String
hidden state =
    Going.hidden state


{-| The motion of every part that has left its resting place.
-}
pose : State -> List ( String, Pose )
pose state =
    List.concat
        [ Exterior.Case.pose state
        , Exterior.TimeDial.pose state
        , Exterior.CalendarDial.pose state
        , Year.pose state
        , Calendar.pose state
        , DateRepeater.pose state
        , Alarm.pose state
        , Strike.pose state
        , Keyless.pose state
        , Going.pose state
        , Frame.pose state
        ]


fits : List Fit
fits =
    List.concat
        [ Exterior.Case.fits
        , Exterior.TimeDial.fits
        , Exterior.CalendarDial.fits
        , Year.fits
        , Calendar.fits
        , DateRepeater.fits
        , Alarm.fits
        , Strike.fits
        , Keyless.fits
        , Going.fits
        , Frame.fits
        ]


studies : List Study
studies =
    List.concat
        [ Exterior.Case.studies
        , Exterior.TimeDial.studies
        , Exterior.CalendarDial.studies
        , Year.studies
        , Calendar.studies
        , DateRepeater.studies
        , Alarm.studies
        , Strike.studies
        , Keyless.studies
        , Going.studies
        , Frame.studies
        ]
