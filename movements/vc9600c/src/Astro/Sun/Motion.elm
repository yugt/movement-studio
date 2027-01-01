module Astro.Sun.Motion exposing
    ( backSense
    , backTrack
    , culmination
    , dayLength
    , dayLengthTrack
    , declination
    , equation
    , equationTrack
    , gain
    , height
    , heightTrack
    , lever
    , sunPosition
    , sunrise
    , sunriseTrack
    , sunset
    , sunsetTrack
    , targets
    , zodiac
    )

{-| What the sun works show, read from the levers in the year wheel's grooves and from the trains. Angles are
degrees clockwise from 12 on the scales of `Show`, which says what they should be.

Culmination shares the equation's arbor and declination the height's: the scales differ by a constant, because
noon in Geneva comes 12:35.4 less the equation, and noon height is 43.8 degrees plus the declination (inferred;
the patent shows only the four grooves). Day length has its own, fifth, groove (inferred; the patent study
suggests a differential).

-}

import Astro.Sun.Cam as Cam exposing (Track)
import Astro.Sun.Plan as Plan exposing (BackTrain)
import Model exposing (State)
import Show
import Sky


at : Float -> State
at civil =
    let
        rest =
            Model.rest
    in
    { rest | civil = civil }


{-| A reading taken once a day, joined from noon to noon: a groove cannot step at midnight.
-}
noonly : (State -> Float) -> Float -> Float
noonly display civil =
    let
        k =
            toFloat (floor (civil - 0.5))

        u =
            civil - 0.5 - k

        value t =
            display (at t)
    in
    value (k + 0.5) * (1 - u) + value (k + 1.5) * u


{-| What each groove is cut for.
-}
targets : { equation : Float -> Float, height : Float -> Float, sunrise : Float -> Float, sunset : Float -> Float, dayLength : Float -> Float }
targets =
    { equation = \t -> Show.equation (at t)
    , height = noonly Show.height
    , sunrise = noonly Show.sunrise
    , sunset = noonly Show.sunset
    , dayLength = noonly Show.dayLength
    }


{-| The display's angle over the lever's: sector to its pinion (front), and for a back lever on through its
wheels to the ring.
-}
gain : { equation : Float, height : Float, back : BackTrain -> Float }
gain =
    { equation = 138 / 12
    , height = 126 / 24
    , back =
        \t ->
            toFloat t.sector
                / toFloat t.pinionA
                * toFloat t.wheel
                / toFloat t.pinionB
                * toFloat Plan.ringPinion
                / toFloat Plan.ringTeeth
    }


equationTrack : Track
equationTrack =
    Cam.track { pivot = Plan.frontPivot, finger = Plan.equationFinger, gain = gain.equation, sense = 1, value = targets.equation }


heightTrack : Track
heightTrack =
    Cam.track { pivot = Plan.frontPivot, finger = Plan.heightFinger, gain = gain.height, sense = 1, value = targets.height }


{-| One idler between lever and ring: the ring turns with the lever, so a growing reading turns the lever
clockwise.
-}
backSense : Float
backSense =
    -1


backTrack : BackTrain -> (Float -> Float) -> Track
backTrack t value =
    Cam.track { pivot = t.pivot, finger = t.finger, gain = gain.back t, sense = backSense, value = value }


sunriseTrack : Track
sunriseTrack =
    backTrack Plan.sunrise targets.sunrise


sunsetTrack : Track
sunsetTrack =
    backTrack Plan.sunset targets.sunset


dayLengthTrack : Track
dayLengthTrack =
    backTrack Plan.dayLength targets.dayLength


{-| A lever's direction, radians.
-}
lever : Track -> State -> Float
lever track s =
    Cam.contact 0 track (Cam.yearAngle s.civil)


read : Track -> State -> Float
read track s =
    Cam.reading track (lever track s)


equation : State -> Float
equation =
    read equationTrack


{-| The second needle fixed to the equation's arbor. 12:30 is at 180.
-}
culmination : State -> Float
culmination s =
    equation s - 324 + 360 * (Sky.utcOffset - Sky.longitude / 15)


height : State -> Float
height =
    read heightTrack


{-| The second needle on the height's arbor: 90 plus the declination.
-}
declination : State -> Float
declination s =
    height s + Sky.latitude


sunrise : State -> Float
sunrise =
    read sunriseTrack


sunset : State -> Float
sunset =
    read sunsetTrack


dayLength : State -> Float
dayLength =
    read dayLengthTrack


{-| One turn a day from the hour wheel.
-}
sunPosition : State -> Float
sunPosition s =
    Show.sunPosition Model.rest + 360 * (s.civil - Model.rest.civil)


{-| The disc fixed in step with the year wheel: the mean sun, from 0 to 360.
-}
zodiac : State -> Float
zodiac s =
    Sky.wrap 360 (zodiacAtRest + 360 * (s.civil - Model.rest.civil) / Cam.yearDays)


{-| Where the disc is set at rest so that the true sun is evenly ahead and behind over a year.
-}
zodiacAtRest : Float
zodiacAtRest =
    let
        ahead i =
            let
                d =
                    toFloat i * Cam.yearDays / 120
            in
            Sky.wrap180 (Show.zodiac (at (Model.rest.civil + d)) - 360 * d / Cam.yearDays - Show.zodiac Model.rest)
    in
    Show.zodiac Model.rest + List.sum (List.map ahead (List.range 0 119)) / 120
