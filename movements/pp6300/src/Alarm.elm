module Alarm exposing (fits, parts, pose, run, set, settle, studies, toggle)

{-| The 24-hour setting train, trigger and release of the alarm.

The page needs `run` and `settle` about each advance of the clock, `toggle` for
the pusher and `set` for the crown. The alarm does not strike by itself: it
hands the strikework an `AlarmStrike`, which sounds the repeater's sequence for
what the snails then show.

-}

import Alarm.Plan as Plan
import Alarm.Release as Release
import Alarm.Train as Train
import Civil
import Part exposing (Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State)


run : Float -> State -> State
run =
    Plan.run


settle : State -> State -> State
settle =
    Plan.settle


toggle : State -> State
toggle =
    Plan.toggle


set : Int -> State -> State
set =
    Plan.set


parts : List Part
parts =
    Train.parts ++ Release.parts


pose : State -> List ( String, Pose )
pose state =
    Train.pose state ++ Release.pose state


fits : List Fit
fits =
    []


at : Int -> Int -> { armed : Bool, minutes : Int } -> State
at hour minute alarm =
    let
        state =
            State.initial (Civil.seconds { year = 2026, month = 3, day = 14, hour = hour, minute = minute, second = 0 })
    in
    { state | alarm = alarm }


studies : List Study
studies =
    let
        set7 armed =
            { armed = armed, minutes = 420 }
    in
    [ { name = "alarm falls"
      , states =
            List.map (\m -> at 6 m (set7 True)) [ 40, 47, 50, 53, 55, 57, 58, 59 ]
                ++ List.map (\m -> at 7 m (set7 True)) [ 0, 5, 12, 14 ]
      }
    , { name = "alarm setting"
      , states =
            List.map (\i -> at 10 8 { armed = False, minutes = 15 * 4 * i }) (List.range 0 23)
                ++ List.map (\i -> at 10 8 { armed = False, minutes = 15 * i }) (List.range 1 7)
      }
    , { name = "alarm hour drive"
      , states = List.map (\i -> at i (7 * i) (set7 True)) (List.range 0 11)
      }
    ]
