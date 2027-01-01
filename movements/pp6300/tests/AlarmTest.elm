module AlarmTest exposing (suite)

{-| The alarm against the owner's manual and plain arithmetic.
-}

import Alarm
import Alarm.Release as Release
import Alarm.Train as Train
import Civil
import Expect
import State exposing (State, StrikeKind(..))
import Strike
import Strike.Plan exposing (Hammer(..))
import Test exposing (Test, describe, test)


at : Int -> Int -> Int -> Int -> State
at hour minute sec set =
    let
        state =
            State.initial (Civil.seconds { year = 2027, month = 3, day = 14, hour = hour, minute = minute, second = toFloat sec })
    in
    { state | alarm = { armed = True, minutes = set } }


{-| One second of the page's clock.
-}
second : State -> State
second before =
    let
        after =
            State.advance { real = 1, watch = 1 } before
    in
    Alarm.run before.seconds after |> Strike.run before.seconds |> Alarm.settle after


run : Int -> State -> State
run n state =
    List.foldl (\_ -> second) state (List.range 1 n)


count : Hammer -> State -> Int
count hammer state =
    Strike.blows state |> List.filter (\b -> b.hammer == hammer) |> List.length


suite : Test
suite =
    describe "alarm"
        [ test "set for 8:45 it strikes at 8:43: eight hours, two quarters, thirteen minutes" <|
            \_ ->
                let
                    state =
                        run 2 (at 8 42 59 525)
                in
                ( Maybe.map .kind state.striking
                , ( count Low state, count Middle state, count High state )
                )
                    -- two triples are high, low, middle twice
                    |> Expect.equal ( Just AlarmStrike, ( 10, 2, 15 ) )
        , test "disarmed it does not strike" <|
            \_ ->
                let
                    state =
                        at 8 42 59 525
                in
                (run 2 { state | alarm = { armed = False, minutes = 525 } }).striking
                    |> Expect.equal Nothing
        , test "armed, the quarter passes in silence" <|
            \_ ->
                (run 2 (at 8 29 59 525)).striking |> Expect.equal Nothing
        , test "the window turns white once it has sounded" <|
            \_ ->
                let
                    state =
                        run 45 (at 8 42 59 525)
                in
                ( state.striking, state.alarm.armed ) |> Expect.equal ( Nothing, False )
        , test "the trigger wheel stands at zero when the clock reads the set time" <|
            \_ ->
                [ 0, 525, 1425 ]
                    |> List.map
                        (\m ->
                            let
                                turn =
                                    Train.triggerTurn (at (m // 60) (modBy 60 m) 0 m) / (2 * pi)
                            in
                            abs (turn - toFloat (round turn))
                        )
                    |> List.all (\e -> e < 0.002)
                    |> Expect.equal True
        , test "the release lever drops only at the set time, two minutes before it" <|
            \_ ->
                let
                    -- fully dropped is no lift; a held lever is lifted by a cam
                    down state =
                        abs (Release.leverTurn state) < 0.004
                in
                ( [ down (at 8 43 20 525), down (at 8 44 0 525) ]
                , [ down (at 8 42 0 525), down (at 8 28 20 525), down (at 9 43 20 525), down (at 20 43 20 525) ]
                )
                    |> Expect.equal ( [ True, True ], [ False, False, False, False ] )
        , test "a cam set a quarter off would not let the lever down" <|
            \_ ->
                abs (Release.leverTurn (at 8 43 20 540)) |> Expect.greaterThan 0.004
        , test "the set time moves by quarters, and not while armed" <|
            \_ ->
                let
                    state =
                        at 1 0 0 420

                    off =
                        Alarm.toggle state
                in
                ( (Alarm.set 1 off).alarm.minutes, (Alarm.set 1 state).alarm.minutes )
                    |> Expect.equal ( 435, 420 )
        ]
