module DriveTest exposing (suite)

import Drive
import Expect
import Model
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "Drive"
        [ test "civil time reads and writes as a date" <|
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
                Expect.equal ( 3 + 8 + 4, 3 ) ( List.length (Drive.blows (strike True)), List.length (Drive.blows (strike False)) )
        , test "a push is held briefly and winding ends on a whole turn" <|
            \_ ->
                let
                    wound =
                        Drive.wind Model.rest |> Drive.advance 1.5 0
                in
                Expect.equal ( Just "split", Nothing, 6 * pi )
                    ( Maybe.map .button (Drive.chronoSplit Model.rest).press
                    , (Drive.advance 0.5 0 (Drive.chronoSplit Model.rest)).press
                    , Drive.stemAngle wound
                    )
        , test "a strike ends and a running chronograph cannot be reset" <|
            \_ ->
                let
                    started =
                        Model.rest |> Drive.struck |> Drive.chronoStartStop |> Drive.advance 100 1
                in
                Expect.equal ( Nothing, 100 ) ( started.strike, (Drive.chronoReset started).chrono )
        ]
