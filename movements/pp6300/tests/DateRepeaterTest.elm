module DateRepeaterTest exposing (suite)

{-| The date as the snails give it, against arithmetic on every date.
-}

import Calendar
import Civil
import DateRepeater
import DateRepeater.Reading as Reading
import Expect
import State exposing (State, StrikeKind(..))
import Strike
import Strike.Plan exposing (Hammer(..))
import Test exposing (Test, describe, test)


on : Int -> State
on day =
    State.initial (Civil.seconds { year = 2027, month = 1, day = day, hour = 10, minute = 8, second = 0 })


turn : Int -> Float
turn day =
    Reading.snailTurn (on day)


expected : Int -> List Hammer
expected day =
    List.concat (List.repeat (day // 10) [ High, Low ]) ++ List.repeat (modBy 10 day) High


suite : Test
suite =
    describe "date repeater"
        [ test "the feelers find the tens and units of every date" <|
            \_ ->
                List.range 1 31
                    |> List.map (turn >> Reading.read)
                    |> Expect.equalLists (List.map (\d -> ( d // 10, modBy 10 d )) (List.range 1 31))
        , test "the pusher sounds high-low for each ten and high for each unit" <|
            \_ ->
                List.range 1 31
                    |> List.map (\d -> Strike.blows (DateRepeater.press (on d)) |> List.map .hammer)
                    |> Expect.equalLists (List.map expected (List.range 1 31))
        , test "the snails turn the way the date star turns" <|
            \_ ->
                let
                    -- the turn about z of a part
                    about id pose =
                        pose
                            |> List.filter (\( name, _ ) -> name == id)
                            |> List.map (\( _, p ) -> 2 * atan2 p.qz p.qw)

                    state =
                        on 9
                in
                Expect.all
                    (List.map2
                        (\snail star -> \_ -> sin ((snail - star) / 2) |> Expect.within (Expect.Absolute 1.0e-6) 0)
                        (about "date-repeater-snails" (DateRepeater.pose state))
                        (about "calendar-date-arbor" (Calendar.pose state))
                        |> (::) (\_ -> List.length (about "calendar-date-arbor" (Calendar.pose state)) |> Expect.equal 1)
                    )
                    ()
        , test "a snail with one day cut wrong is caught" <|
            \_ ->
                let
                    -- the units snail of the next date under the feeler
                    planted =
                        Reading.fall Reading.units
                            (Reading.outline Reading.units (\d -> modBy 10 (d + 1)))
                            (turn 23)
                in
                round (planted / Reading.units.step) |> Expect.notEqual (modBy 10 23)
        , test "nothing is sounded while the alarm is armed or another strike runs" <|
            \_ ->
                let
                    state =
                        on 23

                    armed =
                        { state | alarm = { armed = True, minutes = 420 } }

                    repeating =
                        Strike.repeat state
                in
                ( DateRepeater.press armed |> .striking
                , DateRepeater.press repeating |> .striking |> Maybe.map .kind
                )
                    |> Expect.equal ( Nothing, Just Repeater )
        ]
