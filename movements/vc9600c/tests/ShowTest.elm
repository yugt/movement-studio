module ShowTest exposing (suite)

import Expect exposing (FloatingPointTolerance(..))
import Model
import Show
import Test exposing (Test, describe, test)


{-| Hands measured in the press picture (measurements/exterior.json, readings), which stands at 10:09.3. The picture's
moon and declination disagree with astronomy by 1.5 days and 1.7 degrees and are not compared.
-}
suite : Test
suite =
    let
        near name tolerance expected actual =
            test name <| \_ -> actual |> Expect.within (Absolute tolerance) expected

        now =
            Model.rest

        picture =
            { now | chrono = 4.034, split = Just 56.464 }
    in
    describe "displays against the press picture"
        [ near "date 29" 0.5 (29.016 * 360 / 31) (Show.date now)
        , near "week 35" 1 (34.948 * 360 / 52) (Show.week now)
        , near "equation" 3 (324 + 6 * 0.998) (Show.equation now)
        , near "culmination" 3 (6 * 35.935) (Show.culmination now)
        , near "height" 1 52.913 (Show.height now)
        , near "sunrise" 2 (15 * (5.909 - 12)) (Show.sunrise now)
        , near "sunset" 2 (15 * (19.327 - 12)) (Show.sunset now)
        , near "second zone" 3 (15 * 9.173) (Show.zoneHour now)
        , near "star counter" 0.1 21.052 (Show.starHours picture)
        ]
