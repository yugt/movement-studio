module Going.Gear exposing
    ( beatsPerHour
    , centrePinion
    , centreWheel
    , crossed
    , escapePinion
    , fourthPinion
    , fourthWheel
    , meshes
    , outline
    , phase
    , pinion
    , settingWheel
    , third
    , thirdPinion
    , thirdWheel
    , turn
    , wheels
    )

{-| The going wheels as this module cuts them.

`Layout` puts the third arbor 3.74 mm from the centre, which leaves 0.12 mm
between the third wheel's teeth and the centre axis, less than the staff of the
centre arbor that has to reach the calendar. Here the third arbor stands 3.95 mm
out, as far from the fourth as its mesh asks, and the centre wheel and third pinion take
the module that fits. Every other wheel is `Layout`'s own.

-}

import Cad.Solid exposing (Solid)
import Kit
import Kit.Wheel as Wheel
import Layout exposing (Arbor, Rate, Wheel)
import Watch.Cycloid as Cycloid


third : Arbor
third =
    let
        old =
            Layout.third

        fourth =
            Layout.fourth

        ( near, far ) =
            ( 3.95, 3.995 )

        span =
            sqrt (fourth.x ^ 2 + fourth.y ^ 2)

        along =
            (near ^ 2 - far ^ 2 + span ^ 2) / (2 * span)

        aside =
            sqrt (near ^ 2 - along ^ 2)

        ( ux, uy ) =
            ( fourth.x / span, fourth.y / span )
    in
    { old | x = along * ux - aside * uy, y = along * uy + aside * ux }


centreModule : Float
centreModule =
    2 * sqrt (third.x ^ 2 + third.y ^ 2) / toFloat (Layout.centreWheel.teeth + Layout.thirdPinion.teeth)


centrePinion : Wheel
centrePinion =
    Layout.centrePinion


centreWheel : Wheel
centreWheel =
    let
        w =
            Layout.centreWheel
    in
    { w | mod = centreModule }


thirdPinion : Wheel
thirdPinion =
    let
        w =
            Layout.thirdPinion
    in
    { w | arbor = third, mod = centreModule }


thirdWheel : Wheel
thirdWheel =
    let
        w =
            Layout.thirdWheel
    in
    { w | arbor = third }


fourthPinion : Wheel
fourthPinion =
    Layout.fourthPinion


fourthWheel : Wheel
fourthWheel =
    Layout.fourthWheel


escapePinion : Wheel
escapePinion =
    Layout.escapePinion


{-| What the crown will turn in position H: a wheel on the plate that meshes
with the minute wheel. `Keyless` drives it.
-}
settingWheel : Wheel
settingWheel =
    let
        mate =
            Layout.minuteWheel

        teeth =
            20

        reach =
            mate.mod * toFloat (mate.teeth + teeth) / 2

        a =
            degrees 20
    in
    Wheel "setting-wheel"
        { id = "setting"
        , x = mate.arbor.x + reach * cos a
        , y = mate.arbor.y + reach * sin a
        , staff = 0.25
        , evidence = mate.evidence
        }
        teeth
        mate.mod
        mate.z
        mate.evidence


meshes : List ( Wheel, Wheel )
meshes =
    [ ( Layout.goingDrum, Layout.intermediatePinion )
    , ( Layout.intermediateWheel, centrePinion )
    , ( centreWheel, thirdPinion )
    , ( thirdWheel, fourthPinion )
    , ( fourthWheel, escapePinion )
    , ( Layout.cannonPinion, Layout.minuteWheel )
    , ( Layout.minutePinion, Layout.hourWheel )
    , ( Layout.secondZoneGear, Layout.dayNightGear )
    , ( Layout.minuteWheel, settingWheel )
    ]


wheels : List Wheel
wheels =
    Layout.goingDrum :: List.map Tuple.second meshes


phase : Wheel -> Float
phase wheel =
    case List.filter (\( _, b ) -> b.id == wheel.id) meshes of
        ( driver, _ ) :: _ ->
            Cycloid.meshPhase
                { line = atan2 (wheel.arbor.y - driver.arbor.y) (wheel.arbor.x - driver.arbor.x)
                , phase = phase driver
                , n = driver.teeth
                , m = wheel.teeth
                }

        [] ->
            0


partner : Wheel -> Int
partner w =
    meshes
        |> List.filterMap
            (\( a, b ) ->
                if a.id == w.id then
                    Just b.teeth

                else if b.id == w.id then
                    Just a.teeth

                else
                    Nothing
            )
        |> List.head
        |> Maybe.withDefault 10


outline : Wheel -> List Kit.Point
outline w =
    Cycloid.cadOutline (Cycloid.full w.teeth) (Cycloid.full (partner w)) (w.mod * toFloat w.teeth / 2)
        |> List.map (Kit.rotate (phase w) >> Kit.add ( w.arbor.x, w.arbor.y ))


pinion : Wheel -> Solid
pinion w =
    Kit.prism w.z { outline = outline w, windows = [], holes = [] }


{-| A wheel crossed out, with five arms.
-}
crossed : Wheel -> Solid
crossed w =
    Kit.prism w.z
        { outline = outline w
        , windows =
            Wheel.windows ( w.arbor.x, w.arbor.y )
                { hub = w.arbor.staff + 0.35
                , outer = w.mod * toFloat w.teeth / 2 - 0.35
                , spokes = 5
                , arm = 0.35
                , turn = phase w
                }
        , holes = []
        }


beatsPerHour : Float
beatsPerHour =
    toFloat Layout.going.vibrationsPerHour


{-| How far an arbor at this rate has turned after so many beats.
-}
turn : Rate -> Float -> Float
turn r beats =
    let
        whole =
            toFloat r.hours * beatsPerHour

        x =
            toFloat r.turns * beats / whole
    in
    2 * pi * (x - toFloat (floor x))
