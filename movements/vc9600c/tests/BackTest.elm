module BackTest exposing (suite)

import Dict
import Expect exposing (FloatingPointTolerance(..))
import Exterior.Back as Back
import Layout
import Model exposing (Pose, State)
import Show
import Sky
import Sky.Map
import Test exposing (Test, describe, test)


poseOf : State -> String -> Pose
poseOf s id =
    Dict.fromList (Back.pose s) |> Dict.get id |> Maybe.withDefault Model.still


{-| Where a point of a part (model coordinates at rest) stands in the state `s`, as seen from the back.
-}
seen : State -> String -> ( Float, Float ) -> ( Float, Float )
seen s id ( x, y ) =
    let
        p =
            poseOf s id
    in
    ( -(p.x + x * cos p.angle - y * sin p.angle), p.y + x * sin p.angle + y * cos p.angle )


clockwise : ( Float, Float ) -> ( Float, Float ) -> Float
clockwise ( cx, cy ) ( x, y ) =
    Sky.wrap 360 (atan2 (x - cx) (y - cy) * 180 / pi)


picture : State
picture =
    let
        s =
            Model.rest
    in
    { s | chrono = 4.034, split = Just 56.464 }


{-| The hour figure the triangle points at: figure 0 is opposite the split hand's tip and they rise
counter-clockwise; the triangle is opposite the other tip.
-}
hoursRead : State -> String -> String -> Float
hoursRead s figures triangle =
    let
        opposite id =
            clockwise ( 0, 0 ) (seen s id ( 0, -1 ))
    in
    Sky.wrap 360 (opposite figures - opposite triangle) / 15


apart : ( Float, Float ) -> ( Float, Float ) -> Float
apart ( a, b ) ( c, d ) =
    sqrt ((a - c) ^ 2 + (b - d) ^ 2)


suite : Test
suite =
    describe "star face"
        [ test "the star counter reads the measured 21 h in the picture state" <|
            \_ ->
                hoursRead picture "back-star-disc" "back-triangle-disc"
                    |> Expect.within (Absolute 0.1) 21.05
        , test "planted fault: discs on the wrong arbors read the complement" <|
            \_ ->
                hoursRead picture "back-triangle-disc" "back-star-disc"
                    |> Expect.within (Absolute 0.1) (24 - 21.05)
        , test "the sky disc carries a star where Sky.Map puts it" <|
            \_ ->
                let
                    later =
                        { picture | civil = Model.rest.civil + 40.3 }

                    -- Vega
                    star s =
                        Sky.Map.starPoint (Sky.Map.discAngle s.civil) 279.23 38.78

                    ( x, y ) =
                        star Model.rest
                in
                apart (seen later "back-sky-disc" ( -x, y )) (star later)
                    |> Expect.within (Absolute 0.001) 0
        , test "the green end of the reserve disc stands at Show.reserve" <|
            \_ ->
                let
                    s =
                        { picture | reserve = 0.72 }

                    end =
                        -- the boundary is drawn at 265 degrees on the disc at rest
                        ( -17 * sin (degrees 265), 17 * cos (degrees 265) )
                in
                clockwise ( 0, 0 ) (seen s "back-reserve-disc" end)
                    |> Expect.within (Absolute 0.001) (Show.reserve s)
        , test "after five minutes the counter shows 5 at the index" <|
            \_ ->
                let
                    s =
                        { picture | chrono = 300 }

                    ( cx, cy ) =
                        Layout.counterAxis

                    -- figure 5 is drawn 30 degrees clockwise of 12
                    five =
                        ( cx - 3 * sin (degrees 30), cy + 3 * cos (degrees 30) )

                    angle =
                        clockwise ( -cx, cy ) (seen s "back-counter-disc" five)
                in
                Sky.wrap180 angle |> Expect.within (Absolute 0.001) 0
        , test "every posed part exists" <|
            \_ ->
                List.filter (\( id, _ ) -> not (List.any (\p -> p.id == id) Back.parts)) (Back.pose picture)
                    |> Expect.equal []
        ]
