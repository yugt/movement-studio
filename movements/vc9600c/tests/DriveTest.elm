module DriveTest exposing (suite)

import Base.Strike
import Drive
import Expect
import Model
import Show
import Test exposing (Test, describe, test)
import Time


suite : Test
suite =
    describe "Drive"
        [ test "slow frames catch up to the audio epoch while the train stays bounded" <|
            \_ ->
                let
                    initial =
                        Drive.struck Model.rest

                    frame ms =
                        Drive.advanceFrame (Just (Time.millisToPosix 1050)) (Time.millisToPosix ms) 0.25 1

                    after =
                        initial |> frame 1000 |> frame 1642 |> frame 2234
                in
                Expect.equal ( Just 0, Just 1.184, ( initial.running + 0.75, Nothing ) )
                    ( Maybe.map .seconds (frame 1000 initial).strike, Maybe.map .seconds after.strike, ( after.running, (frame 90000 after).strike ) )
        , test "civil time reads and writes as a date" <|
            \_ ->
                List.map (Drive.parseDate >> Maybe.map Drive.dateText)
                    [ "2000-01-01T00:00", "2024-02-29T23:59", "2100-03-01T12:30", "1999-12-31T06:05" ]
                    |> Expect.equal (List.map Just [ "2000-01-01T00:00", "2024-02-29T23:59", "2100-03-01T12:30", "1999-12-31T06:05" ])
        , test "the model's rest time is the press date" <|
            \_ -> Expect.equal "2025-08-29T10:10" (Drive.dateText Model.rest.civil)
        , test "a strike counts hours, quarters and minutes of the time shown" <|
            \_ ->
                let
                    rest =
                        Model.rest

                    at time =
                        Drive.struck { rest | civil = Maybe.withDefault 0 (Drive.parseDate ("2025-08-29T" ++ time)) }
                            |> .strike
                            |> Maybe.map (\k -> ( k.hours, k.quarters, k.minutes ))
                in
                Expect.equal [ Just ( 12, 3, 14 ), Just ( 1, 0, 1 ), Just ( 10, 0, 10 ) ] [ at "00:59", at "13:01", at "10:10" ]
        , test "hours only leaves out quarters and minutes" <|
            \_ ->
                let
                    strike full =
                        { seconds = 0, hours = 3, quarters = 2, minutes = 4, full = full }
                in
                Expect.equal ( 3 + 8 + 4, 3 ) ( List.length (Base.Strike.blows (strike True)), List.length (Base.Strike.blows (strike False)) )
        , test "a push is held briefly" <|
            \_ ->
                Expect.equal ( Just "split", Nothing )
                    ( Maybe.map .button (Drive.chronoSplit Model.rest).press
                    , (Drive.advance 0.5 0 (Drive.chronoSplit Model.rest)).press
                    )
        , test "the watch runs 72 hours, stops, and runs again when wound" <|
            \_ ->
                let
                    rest =
                        Model.rest

                    down =
                        Drive.advance 1 (80 * 3600) rest

                    still =
                        Drive.advance 1 1 down

                    wound =
                        Drive.wind still |> Drive.advance 6 1

                    full =
                        Drive.advance 7 1 wound
                in
                Expect.all
                    [ \_ -> Expect.within (Expect.Absolute 1) (72 * 3600) down.running
                    , \_ -> Expect.equal ( 0, down.running, down.civil ) ( down.reserve, still.running, still.civil )
                    , \_ -> Expect.within (Expect.Absolute 1.0e-6) 0.5 wound.reserve
                    , \_ -> Expect.equal ( 1, Nothing ) ( full.reserve, full.press )
                    ]
                    ()
        , test "the lower pusher steps start, stop, reset and never restarts" <|
            \_ ->
                let
                    step =
                        Drive.chronoPush >> Drive.advance 10 1

                    seen s =
                        ( s.chronoOn, round s.chrono )
                in
                Expect.equal [ ( True, 10 ), ( False, 10 ), ( False, 0 ), ( True, 10 ) ]
                    (List.map (\n -> seen (List.foldl (\_ -> step) Model.rest (List.range 1 n))) [ 1, 2, 3, 4 ])
        , test "a strike ends by itself" <|
            \_ ->
                Expect.equal Nothing (Model.rest |> Drive.struck |> Drive.advance 100 1).strike
        , test "the strike locks out winding, including a wind already in progress" <|
            \_ ->
                let
                    rest =
                        Model.rest

                    partial =
                        { rest | reserve = 0.25 }

                    strike =
                        partial |> Drive.wind |> Drive.struck

                    unlocked =
                        strike |> Drive.advance 100 0 |> Drive.wind
                in
                Expect.equal ( Nothing, 0.25, Just "wind" )
                    ( strike.press
                    , (strike |> Drive.wind |> Drive.advance 1 0).reserve
                    , Maybe.map .button unlocked.press
                    )
        , test "a released split hand flies back to the chronograph hand the shorter way" <|
            \_ ->
                let
                    rest =
                        Model.rest

                    released =
                        Drive.chronoSplit { rest | chrono = 70, split = Just 5 }

                    at seconds =
                        Show.split { released | press = Maybe.map (\p -> { p | seconds = seconds }) released.press }
                in
                Expect.all
                    [ \_ -> Expect.within (Expect.Absolute 1.0e-9) 390 (at 0)
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) 405 (at 0.075)
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) 420 (at 0.15)
                    ]
                    ()
        ]
