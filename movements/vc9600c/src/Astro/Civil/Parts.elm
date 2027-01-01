module Astro.Civil.Parts exposing (parts, wheels)

import Astro.Civil.Plan as Plan exposing (Level, Train)
import Cad.Solid exposing (Solid(..))
import Finish
import Gear
import Model exposing (Evidence(..), Part, Wheel)


part : String -> String -> Int -> Int -> Solid -> Part
part id name color level solid =
    { id = "astro." ++ id
    , name = name
    , group = "Astro.Civil"
    , solid = solid
    , color = color
    , level = level
    , evidence = Inferred
    , source = "inferred: docs/DESIGN.md module works"
    }


coupling : Part -> Part
coupling p =
    { p | evidence = Patent, source = "CH719732B1: one sliding coupling, unequal pins; Monochrome: sapphire" }


zoneTime : Part -> Part
zoneTime p =
    { p | evidence = Patent, source = "EP4361738A1: differential, star and brake; teeth and shapes inferred" }


parts : List Part
parts =
    centreParts ++ minuteTrain ++ zoneParts ++ cityDrive ++ correction



-- Helpers


height : Level -> Float
height ( from, to ) =
    to - from


gear : Gear.Point -> Train -> Level -> Float -> Float -> Int -> Solid
gear at train level phase bore arms =
    Gear.wheel { at = at, z = Tuple.first level, height = height level, teeth = train.teeth, module_ = train.module_, phase = phase, bore = bore, arms = arms }


leaves : Gear.Point -> Train -> Level -> Float -> Float -> Solid
leaves at train level phase bore =
    Gear.pinion { at = at, z = Tuple.first level, height = height level, leaves = train.teeth, module_ = train.module_, phase = phase, bore = bore }


tube : Gear.Point -> Level -> Float -> Float -> Solid
tube at level bore radius =
    Gear.disc { at = at, z = Tuple.first level, height = height level, radius = radius, bore = bore }


rod : Gear.Point -> Float -> Float -> Float -> Solid
rod at from to radius =
    tube at ( from, to ) 0 radius


lever : Level -> List ( Gear.Point, Float ) -> List ( Gear.Point, Float ) -> Solid
lever level path bores =
    Gear.lever { path = path, bores = bores, z = Tuple.first level, height = height level }


prism : Level -> List Gear.Point -> List (List Gear.Point) -> Solid
prism level outline holes =
    Prism { outline = outline, holes = holes, zMin = Tuple.first level, height = height level }


stud : String -> String -> Gear.Point -> Float -> Part
stud id name at top =
    part id name Finish.steel 22 (rod at Plan.arborBack top 0.14)



-- Phases: each wheel has its teeth in the gaps of the one that drives it.


into : Gear.Point -> Train -> Float -> Gear.Point -> Train -> Float
into a trainA phase b trainB =
    Gear.meshPhase { at = a, teeth = trainA.teeth, phase = phase } { at = b, teeth = trainB.teeth }


minuteWheelPhase : Float
minuteWheelPhase =
    into Plan.centre Plan.cannon 0 Plan.minuteAxis Plan.minuteWheel


hourWheelPhase : Float
hourWheelPhase =
    into Plan.minuteAxis Plan.minutePinion 0 Plan.centre Plan.hourWheel


idler1Phase : Float
idler1Phase =
    into Plan.centre Plan.cannon 0 Plan.idler1Axis Plan.idler


idler2Phase : Float
idler2Phase =
    into Plan.idler1Axis Plan.idler idler1Phase Plan.idler2Axis Plan.idler


idler3Phase : Float
idler3Phase =
    into Plan.idler2Axis Plan.idler idler2Phase Plan.idler3Axis Plan.idler


zonePinionPhase : Float
zonePinionPhase =
    into Plan.idler3Axis Plan.idler idler3Phase Plan.zone Plan.zonePinion


localWheelPhase : Float
localWheelPhase =
    into Plan.zone Plan.zonePinion zonePinionPhase Plan.localAxis Plan.localWheel


inputPhase : Float
inputPhase =
    into Plan.localAxis Plan.localPinion 0 Plan.zone Plan.inputWheel


planetPhase : Float
planetPhase =
    into Plan.zone Plan.sun 0 Plan.planetAxis Plan.planet


{-| The inside teeth of the ring take the planet, which hangs at 90 degrees.
-}
ringPhase : Float
ringPhase =
    let
        line =
            pi / 2

        u =
            (line - planetPhase) * toFloat Plan.planet.teeth / (2 * pi) + 0.5
    in
    line - u * 2 * pi / toFloat Plan.ringInside.teeth


mobileWheelPhase : Float
mobileWheelPhase =
    into Plan.zone Plan.ringOutside 0 Plan.mobileAxis Plan.mobileWheel


cityWheelPhase : Float
cityWheelPhase =
    into Plan.mobileAxis Plan.mobilePinion 0 Plan.cityArborAxis Plan.cityWheel


wheels : List Wheel
wheels =
    let
        w id arbor ( x, y ) train level =
            { id = id, arbor = arbor, x = x, y = y, teeth = train.teeth, module_ = train.module_, z = Tuple.first level, height = height level }
    in
    [ w "civil-cannon" "cannon" Plan.centre Plan.cannon Plan.minuteLevel
    , w "civil-minute-wheel" "minute-wheel" Plan.minuteAxis Plan.minuteWheel Plan.minuteLevel
    , w "civil-minute-pinion" "minute-wheel" Plan.minuteAxis Plan.minutePinion Plan.hourLevel
    , w "civil-hour-wheel" "hour-wheel" Plan.centre Plan.hourWheel Plan.hourLevel
    , w "civil-hour-drive" "hour-wheel" Plan.centre Plan.hourDrive Plan.driveLevel
    , w "zone-idler-1" "zone-idler-1" Plan.idler1Axis Plan.idler Plan.minuteLevel
    , w "zone-idler-2" "zone-idler-2" Plan.idler2Axis Plan.idler Plan.minuteLevel
    , w "zone-idler-3" "zone-idler-3" Plan.idler3Axis Plan.idler Plan.minuteLevel
    , w "zone-minute-pinion" "zone-minute" Plan.zone Plan.zonePinion Plan.minuteLevel
    , w "zone-local-wheel" "zone-local-wheel" Plan.localAxis Plan.localWheel Plan.minuteLevel
    , w "zone-local-pinion" "zone-local-wheel" Plan.localAxis Plan.localPinion Plan.hourLevel
    , w "zone-input" "zone-sun" Plan.zone Plan.inputWheel Plan.hourLevel
    , w "zone-sun" "zone-sun" Plan.zone Plan.sun Plan.differentialLevel
    , w "zone-planet" "zone-planet" Plan.planetAxis Plan.planet Plan.differentialLevel
    , w "zone-ring-inside" "zone-ring" Plan.zone Plan.ringInside Plan.differentialLevel
    , w "zone-ring-outside" "zone-ring" Plan.zone Plan.ringOutside Plan.differentialLevel
    , w "zone-mobile-wheel" "zone-mobile" Plan.mobileAxis Plan.mobileWheel Plan.differentialLevel
    , w "zone-mobile-pinion" "zone-mobile" Plan.mobileAxis Plan.mobilePinion Plan.cityLevel
    , w "city-wheel" "city-wheel" Plan.cityArborAxis Plan.cityWheel Plan.cityLevel
    , w "city-pinion" "city-wheel" Plan.cityArborAxis Plan.cityPinion Plan.discLevel
    , w "city-ring" "disc-city" Plan.cityAxis Plan.cityRing Plan.discLevel
    ]



-- Coupling and centre motion work


{-| The centre pin fits closely; the two others differ, so the module seats at one angle only.
-}
pins : List ( Gear.Point, Float )
pins =
    [ ( ( 0, 0 ), 0.22 ), ( ( 0.62, 0 ), 0.17 ), ( ( -0.62, 0 ), 0.12 ) ]


centreParts : List Part
centreParts =
    [ coupling
        (part "coupling-driver"
            "Coupling, driving member with three pins"
            Finish.crystal
            20
            (Gear.union (rod Plan.centre 8.16 8.27 0.9 :: List.map (\( at, r ) -> rod at 8.25 8.46 r) pins))
        )
    , coupling
        (part "coupling-driven"
            "Coupling, driven member"
            Finish.crystal
            21
            (Cut (rod Plan.centre 8.29 8.55 1)
                (List.map (\( at, r ) -> rod at 8.28 8.48 (r + 0.01)) pins)
            )
        )
    , part "cannon"
        "Cannon pinion and minute arbor"
        Finish.steel
        22
        (Gear.union
            [ Gear.arbor Plan.centre 8.55 [ ( 11.9 - 8.55, 0.35 ), ( 12.3 - 11.9, 0.3 ) ]
            , leaves Plan.centre Plan.cannon Plan.minuteLevel 0 0
            ]
        )
    , part "hour-wheel"
        "Hour wheel, pipe and 24-hour drive wheel"
        Finish.brushedGold
        24
        (Gear.union
            [ tube Plan.centre ( Tuple.first Plan.hourLevel, 11.85 ) 0.37 0.55
            , gear Plan.centre Plan.hourWheel Plan.hourLevel hourWheelPhase 0.45 0
            , gear Plan.centre Plan.hourDrive Plan.driveLevel 0 0.45 5
            ]
        )
    ]


minuteTrain : List Part
minuteTrain =
    let
        idlerPart n at phase =
            [ stud ("zone-idler-" ++ n ++ "-stud") ("Zone idler stud " ++ n) at 8.87
            , part ("zone-idler-" ++ n) ("Zone minute idler " ++ n) Finish.brushedGold 23 (gear at Plan.idler Plan.minuteLevel phase 0.15 4)
            ]
    in
    [ stud "minute-stud" "Minute wheel stud" Plan.minuteAxis 9.08
    , part "minute-wheel"
        "Minute wheel and pinion"
        Finish.brushedGold
        23
        (Gear.union
            [ gear Plan.minuteAxis Plan.minuteWheel Plan.minuteLevel minuteWheelPhase 0.15 4
            , leaves Plan.minuteAxis Plan.minutePinion ( 8.84, Tuple.second Plan.hourLevel ) 0 0.15
            ]
        )
    ]
        ++ idlerPart "1" Plan.idler1Axis idler1Phase
        ++ idlerPart "2" Plan.idler2Axis idler2Phase
        ++ idlerPart "3" Plan.idler3Axis idler3Phase



-- Second zone and world time, coaxial


zoneParts : List Part
zoneParts =
    [ part "zone-minute"
        "Zone minute arbor and pinion"
        Finish.steel
        22
        (Gear.union
            [ Gear.arbor Plan.zone Plan.arborBack [ ( 0.25, 0.15 ), ( 11.5 - Plan.arborBack - 0.25, 0.2 ) ]
            , leaves Plan.zone Plan.zonePinion Plan.minuteLevel zonePinionPhase 0
            ]
        )
    , stud "zone-local-stud" "Local minute wheel stud" Plan.localAxis 9.1
    , zoneTime
        (part "zone-local-wheel"
            "Local minute wheel and pinion"
            Finish.brushedGold
            23
            (Gear.union
                [ gear Plan.localAxis Plan.localWheel Plan.minuteLevel localWheelPhase 0.15 4
                , leaves Plan.localAxis Plan.localPinion ( 8.84, Tuple.second Plan.hourLevel ) 0 0.15
                ]
            )
        )
    , zoneTime
        (part "zone-sun"
            "Differential sun wheel and pinion"
            Finish.steel
            24
            (Gear.union
                [ tube Plan.zone ( Tuple.first Plan.hourLevel, Tuple.second Plan.differentialLevel ) 0.23 0.35
                , gear Plan.zone Plan.inputWheel Plan.hourLevel inputPhase 0.3 0
                , leaves Plan.zone Plan.sun Plan.differentialLevel 0 0.3
                ]
            )
        )
    , zoneTime
        (part "zone-ring"
            "Differential ring, toothed inside and out"
            Finish.brushedGold
            25
            (Gear.union
                [ tube Plan.zone Plan.ringWeb 0.36 2.5
                , Gear.ring
                    { at = Plan.zone
                    , z = 9.15
                    , height = Tuple.second Plan.differentialLevel - 9.15
                    , teeth = Plan.ringInside.teeth
                    , module_ = Plan.ringInside.module_
                    , phase = ringPhase
                    , outer = 2.65
                    }
                , gear Plan.zone Plan.ringOutside ( 9.15, Tuple.second Plan.differentialLevel ) 0 2.6 0
                ]
            )
        )
    , zoneTime
        (part "zone-planet"
            "Differential planet"
            Finish.steel
            25
            (leaves Plan.planetAxis Plan.planet Plan.differentialLevel planetPhase 0.13)
        )
    , zoneTime
        (part "zone-carrier"
            "Planet carrier and zone hour pipe"
            Finish.steel
            26
            (Gear.union
                [ tube Plan.zone ( Tuple.first Plan.carrierLevel, 11.35 ) 0.23 0.4
                , lever Plan.carrierLevel [ ( Plan.zone, 0.7 ), ( Plan.planetAxis, 0.4 ) ] [ ( Plan.zone, 0.3 ) ]
                , rod Plan.planetAxis (Tuple.first Plan.differentialLevel) 9.42 0.12
                ]
            )
        )
    ]



-- World time: the names are on a ring toothed inside, with its axis below the zone's


cityDrive : List Part
cityDrive =
    let
        post i at =
            part ("city-post-" ++ String.fromInt (i + 1))
                ("City ring post " ++ String.fromInt (i + 1))
                Finish.steel
                30
                (rod at Plan.bridgeFront 10.62 0.15)
    in
    [ part "city-wheel"
        "City ring arbor with wheel and pinion"
        Finish.brushedGold
        28
        (Gear.union
            [ rod Plan.cityArborAxis 9.55 (Tuple.second Plan.discLevel) 0.15
            , gear Plan.cityArborAxis Plan.cityWheel Plan.cityLevel cityWheelPhase 0 0
            , leaves Plan.cityArborAxis Plan.cityPinion Plan.discLevel cityPinionPhase 0
            ]
        )
    , part "disc-city"
        "World-time city ring"
        Finish.black
        30
        (Gear.ring
            { at = Plan.cityAxis
            , z = Tuple.first Plan.discLevel
            , height = height Plan.discLevel
            , teeth = Plan.cityRing.teeth
            , module_ = Plan.cityRing.module_
            , phase = 0
            , outer = Plan.cityDiscRadii.outer
            }
        )
    ]
        ++ List.indexedMap post Plan.cityPosts


cityPinionPhase : Float
cityPinionPhase =
    Gear.insidePhase { at = Plan.cityAxis, teeth = Plan.cityRing.teeth, phase = 0 }
        { at = Plan.cityArborAxis, teeth = Plan.cityPinion.teeth }



-- Correction mobile, jumper, brake lever, rocker


{-| A V with flanks at 25 degrees, narrower than the gaps of the star, its point `apex` from the mobile's axis.
-}
nose : Float -> Float -> Float -> List Gear.Point
nose angle apex long =
    let
        back =
            Gear.pointAt Plan.mobileAxis (apex + long) angle

        half =
            long * tan (degrees 25)
    in
    [ Gear.pointAt Plan.mobileAxis apex angle, Gear.pointAt back half (angle + pi / 2), Gear.pointAt back half (angle - pi / 2) ]


correction : List Part
correction =
    let
        arbor =
            Gear.union
                [ Gear.arbor Plan.mobileAxis Plan.arborBack [ ( 0.25, 0.15 ), ( 9.94 - Plan.arborBack - 0.25, 0.2 ), ( 10.2 - 9.94, 0.15 ) ]
                , gear Plan.mobileAxis Plan.mobileWheel Plan.differentialLevel mobileWheelPhase 0 0
                , leaves Plan.mobileAxis Plan.mobilePinion Plan.cityLevel 0 0
                , Gear.star
                    { at = Plan.mobileAxis
                    , z = Tuple.first Plan.starLevel
                    , height = height Plan.starLevel
                    , points = Plan.starPoints
                    , tip = Plan.star.tip
                    , root = Plan.star.root
                    , phase = Plan.jumperAngle - pi / toFloat Plan.starPoints
                    , bore = 0
                    }
                ]

        jumper =
            Gear.union
                [ lever Plan.starLevel
                    [ ( Plan.jumperStud, 0.5 ), ( ( 13.1, 3.85 ), 0.25 ), ( Gear.pointAt Plan.mobileAxis 1.25 Plan.jumperAngle, 0.22 ) ]
                    [ ( Plan.jumperStud, 0.14 ) ]
                , prism Plan.starLevel (nose Plan.jumperAngle (Plan.star.root + 0.02) 0.65) []
                ]

        brake =
            Cut
                (Gear.union
                    [ rod Plan.brakeStud (Tuple.first Plan.hourLevel) (Tuple.second Plan.starLevel) 0.4

                    -- Brake, with two teeth that drop into the input wheel.
                    , lever Plan.hourLevel [ ( ( 11.6, -2.65 ), 0.4 ), ( ( 11.45, -1.4 ), 0.35 ), ( ( 11, -0.3 ), 0.35 ) ] []
                    , prism Plan.hourLevel [ ( 11.1, -0.45 ), ( 11.1, 0.4 ), ( 10.38, 0.3 ), ( 10.7, 0.05 ), ( 10.38, -0.22 ) ] []

                    -- Finger that steps the star.
                    , lever Plan.starLevel [ ( ( 11.9, -2.75 ), 0.4 ), ( ( 13, -1 ), 0.35 ), ( ( 13.4, 0.8 ), 0.3 ), ( ( 13.03, 1.75 ), 0.12 ) ] []

                    -- Tail with the two-part slot.
                    , lever Plan.starLevel [ ( ( 11.9, -2.95 ), 0.4 ), ( ( 13.7, -2.65 ), 0.35 ) ] []
                    , prism Plan.starLevel
                        [ ( 13.5, -2.8 ), ( 15, -2.8 ), ( 15, -1.75 ), ( 13.5, -1.75 ) ]
                        [ [ ( 14.72, -2.08 ), ( 14.72, -2.32 ), ( 14.4, -2.34 ), ( 14.2, -2.36 ), ( 14.2, -2.12 ), ( 14.4, -2.1 ) ] ]
                    ]
                )
                [ rod Plan.brakeStud 8.8 10 0.14 ]

        pin =
            ( 14.6, -2.2 )

        rocker =
            Gear.union
                [ lever Plan.cityLevel [ ( pin, 0.3 ), ( Plan.rockerStud, 0.6 ) ] [ ( Plan.rockerStud, 0.14 ) ]
                , lever Plan.cityLevel [ ( Plan.rockerStud, 0.6 ), ( Plan.rockerButton, 0.4 ) ] [ ( Plan.rockerStud, 0.14 ) ]

                -- Down to the height of the corrector.
                , rod Plan.rockerButton 8.65 (Tuple.second Plan.cityLevel) 0.35
                , rod pin (Tuple.first Plan.cityLevel) (Tuple.second Plan.starLevel) 0.1
                ]

        spring =
            lever Plan.cityLevel
                [ ( Plan.springStud, 0.45 ), ( ( 15.3, 2.2 ), 0.18 ), ( ( 15.92, 1.647 ), 0.16 ) ]
                [ ( Plan.springStud, 0.14 ) ]
    in
    [ zoneTime (part "zone-mobile" "Correction mobile with star" Finish.steel 27 arbor)
    , stud "zone-jumper-stud" "Star jumper stud" Plan.jumperStud (Tuple.second Plan.starLevel)
    , zoneTime (part "zone-jumper" "Star jumper" Finish.steel 29 jumper)
    , stud "zone-brake-stud" "Brake lever stud" Plan.brakeStud 9.95
    , zoneTime (part "zone-brake" "Brake lever with finger" Finish.steel 29 brake)
    , stud "zone-rocker-stud" "Corrector rocker stud" Plan.rockerStud 9.74
    , zoneTime (part "zone-rocker" "Corrector rocker" Finish.steel 28 rocker)
    , stud "zone-spring-stud" "Rocker spring stud" Plan.springStud (Tuple.second Plan.cityLevel)
    , part "zone-spring" "Rocker return spring" Finish.steel 28 spring
    ]
