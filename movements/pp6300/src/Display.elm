module Display exposing
    ( Hand(..)
    , Values
    , angle
    , fromState
    , leapCycle
    , moonAge
    , moonDisc
    , yearDigits
    )

{-| What each hand shows. A hand's angle is in degrees clockwise from twelve, as
seen by the reader of its face, and is computed here from plain values only. Each
hand is one line of `angle`, for the module that builds its mechanism to take
over.
-}

import Civil exposing (Date)
import State exposing (Crown(..), State, StrikeMode(..))
import Strike.Mode


type Hand
    = Hour
    | Minute
    | SecondZone
    | AlarmSetting24
    | DateTimeSide
    | GoingReserve
    | StrikeReserve
    | StrikeModeHand
    | CrownPositionHand
    | Hour24
    | Minute24
    | Weekday
    | Month
    | DateCalendarSide
    | LeapYear


type alias Values =
    { seconds : Float -- of the local day
    , zoneHours : Int
    , date : Date
    , weekday : Int -- 0 Monday
    , moonAge : Float -- days since new moon
    , goingReserve : Float -- 0 empty, 1 full
    , strikeReserve : Float
    , mode : StrikeMode
    , crown : Crown
    , alarmMinutes : Int
    }


fromState : State -> Values
fromState state =
    let
        day =
            floor (state.seconds / 86400)
    in
    { seconds = State.secondsOfDay state
    , zoneHours = state.zoneHours
    , date = State.date state
    , weekday = Civil.weekday day
    , moonAge = moonAge state.seconds
    , goingReserve = state.reserve.going
    , strikeReserve = state.reserve.strike
    , mode = state.mode
    , crown = state.crown
    , alarmMinutes = state.alarm.minutes
    }


angle : Hand -> Values -> Float
angle hand v =
    case hand of
        Hour ->
            hours v / 12 * 360

        Minute ->
            minutes v * 6

        SecondZone ->
            (hours v + toFloat v.zoneHours) / 12 * 360

        AlarmSetting24 ->
            toFloat v.alarmMinutes / 1440 * 360

        DateTimeSide ->
            dateBearing v.date.day

        GoingReserve ->
            171.5 - clamp 0 1 v.goingReserve * 164

        StrikeReserve ->
            188.5 + clamp 0 1 v.strikeReserve * 164

        StrikeModeHand ->
            -- The mechanism's cam sets the hand: 223 is grande sonnerie.
            223 - Strike.Mode.handAngle (slideOf v.mode) * 180 / pi

        CrownPositionHand ->
            case v.crown of
                Winding ->
                    157

                AlarmSetting ->
                    136

                HandSetting ->
                    117

        Hour24 ->
            180 + hours v / 24 * 360

        Minute24 ->
            minutes v * 6

        Weekday ->
            toFloat v.weekday * 360 / 7

        Month ->
            toFloat (v.date.month - 1) * 30

        DateCalendarSide ->
            dateBearing v.date.day

        LeapYear ->
            90 * (toFloat (leapCycle v.date.year - 1) + (toFloat v.date.month - 0.5) / 12)


slideOf : StrikeMode -> Float
slideOf mode =
    case mode of
        Silent ->
            -1

        Grande ->
            0

        Petite ->
            1


{-| 31 places, with 31 at the top.
-}
dateBearing : Int -> Float
dateBearing day =
    toFloat (modBy 31 day) * 360 / 31


{-| Hours and minutes of the day as the train counts them: once a vibration,
seven to the second.
-}
hours : Values -> Float
hours v =
    beaten v.seconds / 3600


minutes : Values -> Float
minutes v =
    beaten v.seconds / 60


beaten : Float -> Float
beaten s =
    toFloat (floor (s * 7 + 1.0e-6)) / 7


{-| 1 to 4, and 4 is the leap year. The century rule is left to the calendar's
mechanism.
-}
leapCycle : Int -> Int
leapCycle year =
    modBy 4 (year - 1) + 1


{-| Days since the new moon of 2000-01-06 18:14, at the mean month.
-}
moonAge : Float -> Float
moonAge seconds =
    let
        month =
            29.530588 * 86400

        since =
            seconds - (10962 * 86400 + 18 * 3600 + 14 * 60)
    in
    (since - month * toFloat (floor (since / month))) / 86400


{-| The bearing of one of the two moons on the time side's moon disc: hidden at
270, full at 0 (twelve o'clock).
-}
moonDisc : Values -> Float
moonDisc v =
    -90 + 180 * v.moonAge / 29.530588


yearDigits : Values -> List Int
yearDigits v =
    List.map (\p -> modBy 10 (v.date.year // p)) [ 1000, 100, 10, 1 ]
