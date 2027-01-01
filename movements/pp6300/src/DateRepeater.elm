module DateRepeater exposing (fits, parts, pose, press, studies)

{-| Snails driven from the date star, their feelers, and the pusher that sounds
the date through the differential's second output.

The page needs `press`; the blows are `Strike.blows`, which takes them from
`DateRepeater.Reading`.

-}

import Civil
import DateRepeater.Parts as Parts
import Part exposing (Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State, StrikeKind(..))
import Strike


{-| The "Date" pusher. It does nothing while another strike runs or the alarm is
armed (the owner's manual).
-}
press : State -> State
press =
    Strike.request DateRepeat


parts : List Part
parts =
    Parts.parts


pose : State -> List ( String, Pose )
pose =
    Parts.pose


fits : List Fit
fits =
    []


on : Int -> Float -> State
on day elapsed =
    let
        state =
            State.initial (Civil.seconds { year = 2027, month = 1, day = day, hour = 10, minute = 8, second = 0 })
    in
    if elapsed < 0 then
        state

    else
        { state | striking = Just { kind = DateRepeat, elapsed = elapsed } }


studies : List Study
studies =
    [ { name = "date turns"
      , states = List.map (\d -> on d -1) (List.range 1 31)
      }
    , { name = "feelers on every day"
      , states = List.map (\d -> on d 0.4) (List.range 1 31)
      }
    , { name = "date strike"
      , states = List.map (\i -> on 29 (0.07 * toFloat i)) (List.range 0 8) ++ List.map (\i -> on 29 (0.5 + 0.8 * toFloat i)) (List.range 0 12)
      }
    ]
