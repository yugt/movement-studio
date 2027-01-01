module Alarm.Train exposing (parts, pose, triggerTurn, triggerWheel)

{-| The 24-hour setting train of CH 703 635: the hour wheel, an idler and the
carrier of a differential on the alarm hand's arbor; the arbor carries the input
sun, and the output sun with its pinion drives the trigger wheel, once a day.

The carrier turns with the hour wheel. Turning the arbor in the crown's position
A moves the hand and the trigger wheel together, so that the wheel stands at
zero exactly when the clock reads what the hand shows. The patent's 72 and 72
teeth are 48 and 48 here, to take the drive from the model's own hour wheel; the
planet's and output's counts are hidden in the patent and are ours.

-}

import Cad.Solid exposing (Solid(..))
import Going
import Going.Gear as Gear
import Kit exposing (Point, polar)
import Kit.Lever
import Layout
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State exposing (State)
import Watch.Cycloid as Cycloid


ours : String -> Part.Evidence
ours =
    Part.inferred


patent : String -> Part.Evidence
patent =
    Part.evidence Part.Patent "CH703635"


z : Float -> Float -> Layout.Span
z =
    Kit.span


axis : Point
axis =
    ( Layout.alarmDial.x, Layout.alarmDial.y )


triggerAxis : Point
triggerAxis =
    ( Layout.alarmSetting.x, Layout.alarmSetting.y )


teeth : { carrier : Int, carrierIdler : Int, sunIn : Int, planetA : Int, planetB : Int, sunOut : Int, out : Int, idler : Int, trigger : Int }
teeth =
    { carrier = 48, carrierIdler = 14, sunIn = 32, planetA = 16, planetB = 24, sunOut = 24, out = 42, idler = 25, trigger = 84 }


planetModule : Float
planetModule =
    0.06


{-| Layout gives the trigger wheel 0.09837, which neither reaches the dial's
axis by one idler nor clears the second zone's post; 0.08 does both.
-}
triggerModule : Float
triggerModule =
    0.08


{-| Where two circles about `a` and `b` cross, on the side `side`.
-}
cross : Point -> Float -> Point -> Float -> Float -> Point
cross ( ax, ay ) r0 ( bx, by ) r1 side =
    let
        d =
            sqrt ((bx - ax) ^ 2 + (by - ay) ^ 2)

        a =
            (r0 * r0 - r1 * r1 + d * d) / (2 * d)

        h =
            side * sqrt (max 0 (r0 * r0 - a * a))

        ( ux, uy ) =
            ( (bx - ax) / d, (by - ay) / d )
    in
    ( ax + a * ux - h * uy, ay + a * uy + h * ux )


hourPitch : Float
hourPitch =
    Layout.hourWheel.mod


carrierIdlerAxis : Point
carrierIdlerAxis =
    cross ( 0, 0 )
        (hourPitch * toFloat (Layout.hourWheel.teeth + teeth.carrierIdler) / 2)
        axis
        (hourPitch * toFloat (teeth.carrier + teeth.carrierIdler) / 2)
        1


idlerAxis : Point
idlerAxis =
    cross axis
        (triggerModule * toFloat (teeth.out + teeth.idler) / 2)
        triggerAxis
        (triggerModule * toFloat (teeth.idler + teeth.trigger) / 2)
        -1


orbit : Float
orbit =
    planetModule * toFloat (teeth.sunIn + teeth.planetA) / 2


planetBearing : Float
planetBearing =
    degrees 90


planetAxis : Point
planetAxis =
    polar axis orbit planetBearing


line : Point -> Point -> Float
line ( ax, ay ) ( bx, by ) =
    atan2 (by - ay) (bx - ax)


{-| Resting phases, each from its driver's.
-}
phases : { carrierIdler : Float, carrier : Float, planetA : Float, sunOut : Float, idler : Float, trigger : Float }
phases =
    let
        mesh from to driver n m =
            Cycloid.meshPhase { line = line from to, phase = driver, n = n, m = m }

        hourIdlerPhase =
            mesh ( 0, 0 ) carrierIdlerAxis (Layout.phase Layout.hourWheel) Layout.hourWheel.teeth teeth.carrierIdler

        outIdlerPhase =
            mesh axis idlerAxis 0 teeth.out teeth.idler
    in
    { carrierIdler = hourIdlerPhase
    , carrier = mesh carrierIdlerAxis axis hourIdlerPhase teeth.carrierIdler teeth.carrier
    , planetA = mesh axis planetAxis 0 teeth.sunIn teeth.planetA
    , sunOut = mesh planetAxis axis 0 teeth.planetB teeth.sunOut
    , idler = outIdlerPhase
    , trigger = mesh idlerAxis triggerAxis outIdlerPhase teeth.idler teeth.trigger
    }


gear : Point -> Float -> Int -> Int -> Float -> List Point
gear c m n mate phase =
    Cycloid.cadOutline (Cycloid.full n) (Cycloid.full mate) (m * toFloat n / 2)
        |> List.map (Kit.rotate phase >> Kit.add c)


prism : Layout.Span -> List Point -> List ( Point, Float ) -> Solid
prism level outline holes =
    Kit.prism level { outline = outline, windows = [], holes = holes }


post : Point -> Layout.Span -> Float -> Solid
post at level radius =
    Kit.disc at level radius



-- Parts


{-| The lower cock: a post on the plate, the alarm arbor's bearing and the stud
of the output's idler.
-}
cock : Solid
cock =
    Cut
        (Kit.union
            -- two bars: one bar folded back this sharply mitres into a spike
            [ Kit.Lever.lever (z 9.27 9.39) { path = [ ( cockFoot, 0.35 ), ( axis, 0.35 ) ], bosses = [ ( axis, 0.6 ) ], holes = [] }
            , Kit.Lever.lever (z 9.27 9.39) { path = [ ( axis, 0.35 ), ( idlerAxis, 0.3 ) ], bosses = [], holes = [] }
            , post cockFoot (z 8.1 9.39) 0.35
            , post idlerAxis (z 9.27 9.55) 0.2
            ]
        )
        (Kit.drill (z 9.27 9.39) [ ( axis, 0.15 ) ])


cockFoot : Point
cockFoot =
    ( 0.5, 12.8 )


{-| From the same post up and round to the stud the hour wheel's idler hangs on.
-}
topCock : Solid
topCock =
    Kit.union
        [ post cockFoot (z 9.39 10.45) 0.3
        , Kit.Lever.lever (z 10.31 10.45)
            { path = [ ( cockFoot, 0.3 ), ( ( 1.7, 10 ), 0.25 ), ( ( 1.7, 7 ), 0.25 ), ( ( 1.2, 5 ), 0.25 ), ( carrierIdlerAxis, 0.3 ) ], bosses = [], holes = [] }
        , post carrierIdlerAxis (z 9.95 10.31) 0.2
        ]


{-| The alarm hand's arbor with the input sun.
-}
arbor : Solid
arbor =
    Kit.union
        [ Kit.arbor axis
            [ { radius = 0.15, from = 9.27, to = 9.39 }
            , { radius = 0.45, from = 9.39, to = 9.43 }
            , { radius = 0.3, from = 9.43, to = 10.75 }

            -- through the hand's pipe and bore
            , { radius = 0.2, from = 10.75, to = 11.2 }
            ]
        , prism (z 9.76 9.9) (gear axis planetModule teeth.sunIn teeth.planetA 0) []
        ]


output : Solid
output =
    Cut
        (Kit.union
            [ prism (z 9.43 9.55) (gear axis triggerModule teeth.out teeth.idler 0) []
            , prism (z 9.55 9.72) (gear axis planetModule teeth.sunOut teeth.planetB phases.sunOut) []
            ]
        )
        (Kit.drill (z 9.43 9.72) [ ( axis, 0.3 ) ])


planet : Solid
planet =
    Cut
        (Kit.union
            [ prism (z 9.57 9.76) (gear planetAxis planetModule teeth.planetB teeth.sunOut 0) []
            , prism (z 9.76 9.9) (gear planetAxis planetModule teeth.planetA teeth.sunIn phases.planetA) []
            ]
        )
        (Kit.drill (z 9.57 9.9) [ ( planetAxis, 0.15 ) ])


carrier : Solid
carrier =
    Cut
        (Kit.union
            [ prism (z 10.14 10.27) (gear axis hourPitch teeth.carrier teeth.carrierIdler phases.carrier) []
            , Kit.disc planetAxis (z 9.57 10.14) 0.15
            ]
        )
        (Kit.drill (z 10.14 10.27) [ ( axis, 0.3 ) ])


carrierIdler : Solid
carrierIdler =
    prism (z 9.95 10.27)
        (gear carrierIdlerAxis hourPitch teeth.carrierIdler Layout.hourWheel.teeth phases.carrierIdler)
        [ ( carrierIdlerAxis, 0.2 ) ]


idler : Solid
idler =
    prism (z 9.43 9.55) (gear idlerAxis triggerModule teeth.idler teeth.out phases.idler) [ ( idlerAxis, 0.2 ) ]


{-| The wheel of the trigger cam, without its cam.
-}
triggerWheel : Solid
triggerWheel =
    prism (z 9.43 9.55) (gear triggerAxis triggerModule teeth.trigger teeth.idler phases.trigger) []


part : String -> String -> Finish -> Part.Evidence -> Solid -> Part
part id name finish evidence solid =
    Part.new { id = id, name = name, finish = finish, evidence = evidence } solid


parts : List Part
parts =
    [ part "alarm-cock" "Alarm cock" Nickel (ours "bearing of the alarm arbor and stud of the idler") cock
    , part "alarm-top-cock" "Alarm upper cock" Nickel (ours "the hour wheel's idler hangs from it") topCock
    , part "alarm-arbor" "Alarm hand arbor and input sun" Steel (patent "input 51 carrying the alarm hand 54; teeth ours") arbor |> Part.on Layout.alarmDial.id
    , part "alarm-output" "Differential output sun and pinion" Steel (patent "output 52; teeth ours") output |> Part.on Layout.alarmDial.id
    , part "alarm-planet" "Differential planet" Steel (patent "planet 53a, 53b; teeth ours") planet
    , part "alarm-carrier" "Differential carrier wheel" Brass (patent "wheel 49, turned by the hour wheel; 48 teeth here for the patent's 72") carrier |> Part.on Layout.alarmDial.id
    , part "alarm-hour-idler" "Idler from the hour wheel" Steel (patent "idler 48; 14 teeth here for the patent's 25") carrierIdler
    , part "alarm-trigger-idler" "Idler to the trigger wheel" Steel (ours "25 teeth") idler
    ]


{-| Angle of the trigger wheel: zero when the clock reads the set time, once
round in a day.
-}
triggerTurn : State -> Float
triggerTurn state =
    let
        a =
            angles state
    in
    (2 * a.input - a.carrier) * toFloat teeth.out / toFloat teeth.trigger


angles : State -> { carrier : Float, input : Float }
angles state =
    { carrier = -2 * pi * (Going.hands state).seconds / 43200
    , input = -2 * pi * toFloat state.alarm.minutes / 1440
    }


pose : State -> List ( String, Pose )
pose state =
    let
        a =
            angles state

        c =
            a.carrier

        out =
            2 * a.input - c

        -- The planet's own turn, from the input sun it rolls on.
        spin =
            c - (a.input - c) * toFloat teeth.sunIn / toFloat teeth.planetA

        hour =
            Gear.turn Layout.rate.hour ((Going.hands state).seconds * toFloat Layout.going.vibrationsPerHour / 3600)
    in
    [ ( "alarm-arbor", Pose.turn axis a.input )
    , ( "alarm-output", Pose.turn axis out )
    , ( "alarm-carrier", Pose.turn axis c )
    , ( "alarm-planet", Pose.turn planetAxis (spin - c) |> Pose.andThen (Pose.turn axis c) )
    , ( "alarm-hour-idler", Pose.turn carrierIdlerAxis (-hour * toFloat Layout.hourWheel.teeth / toFloat teeth.carrierIdler) )
    , ( "alarm-trigger-idler", Pose.turn idlerAxis (-out * toFloat teeth.out / toFloat teeth.idler) )
    ]
