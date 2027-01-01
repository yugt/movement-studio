module Astro.Civil exposing (Pipe, cityDisc, hourPipe, meshes, minutePipe, parts, pivots, pose, wheels, zoneHourPipe, zoneMinutePipe)

{-| Motion work, second time zone and world time. The drive comes from the base's centre arbor, one turn an hour.
Angles of the wheels follow from their teeth; only the correction (`State.zone`, whole hours) comes from outside.
-}

import Astro.Civil.Parts as Parts
import Astro.Civil.Plan as Plan
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)


{-| Where a hand sits: the outside radius of its pipe or arbor and its front end.
-}
type alias Pipe =
    { radius : Float, top : Float }


minutePipe : Pipe
minutePipe =
    { radius = 0.3, top = 12.3 }


hourPipe : Pipe
hourPipe =
    { radius = 0.55, top = 11.85 }


zoneMinutePipe : Pipe
zoneMinutePipe =
    { radius = 0.2, top = 11.5 }


zoneHourPipe : Pipe
zoneHourPipe =
    { radius = 0.4, top = 11.35 }


{-| Where the city ring turns and what it covers, for the civil face's disc layout and print.
-}
cityDisc : { x : Float, y : Float, inner : Float, outer : Float, z : Float, height : Float }
cityDisc =
    let
        ( x, y ) =
            Plan.cityAxis

        ( from, to ) =
            Plan.discLevel
    in
    { x = x, y = y, inner = Plan.cityDiscRadii.inner, outer = Plan.cityDiscRadii.outer, z = from, height = to - from }


parts : List Part
parts =
    Parts.parts


wheels : List Wheel
wheels =
    Parts.wheels


{-| Pairs on fixed axes. The planet's two meshes turn with the carrier and are not listed.
-}
meshes : List Mesh
meshes =
    [ ( "civil-cannon", "civil-minute-wheel" )
    , ( "civil-minute-pinion", "civil-hour-wheel" )
    , ( "civil-cannon", "zone-idler-1" )
    , ( "zone-idler-1", "zone-idler-2" )
    , ( "zone-idler-2", "zone-idler-3" )
    , ( "zone-idler-3", "zone-minute-pinion" )
    , ( "zone-minute-pinion", "zone-local-wheel" )
    , ( "zone-local-pinion", "zone-input" )
    , ( "zone-ring-outside", "zone-mobile-wheel" )
    , ( "zone-mobile-pinion", "city-wheel" )
    ]


{-| Bearings in the plate (`side` -1) and bridges (1). Studs are held by the plate.
-}
pivots : List Pivot
pivots =
    let
        at id ( x, y ) z side radius jewel =
            { id = id, x = x, y = y, z = z, side = side, radius = radius, jewel = jewel }

        plate id point radius =
            at id point Plan.arborBack -1 radius True

        bridge id point radius =
            at id point Plan.bridgeFront 1 radius True

        stud ( id, point ) =
            at id point Plan.arborBack -1 0.14 False
    in
    [ at "civil-coupling" Plan.centre 8.29 -1 1 True
    , bridge "civil-hour-pipe" Plan.centre hourPipe.radius
    , plate "zone-minute" Plan.zone 0.15
    , bridge "zone-minute-front" Plan.zone 0.4
    , bridge "city-arbor" Plan.cityArborAxis 0.15
    , plate "zone-mobile-back" Plan.mobileAxis 0.15
    , bridge "zone-mobile-front" Plan.mobileAxis 0.15
    ]
        ++ List.indexedMap (\i p -> at ("city-post-" ++ String.fromInt (i + 1)) p Plan.bridgeFront 1 0.15 False) Plan.cityPosts
        ++ List.map stud
            [ ( "civil-minute-stud", Plan.minuteAxis )
            , ( "zone-idler-1-stud", Plan.idler1Axis )
            , ( "zone-idler-2-stud", Plan.idler2Axis )
            , ( "zone-idler-3-stud", Plan.idler3Axis )
            , ( "zone-local-stud", Plan.localAxis )
            , ( "zone-jumper-stud", Plan.jumperStud )
            , ( "zone-brake-stud", Plan.brakeStud )
            , ( "zone-rocker-stud", Plan.rockerStud )
            , ( "zone-spring-stud", Plan.springStud )
            ]


ratio : Plan.Train -> Plan.Train -> Float
ratio driver driven =
    -(toFloat driver.teeth) / toFloat driven.teeth


{-| 0 between steps, 1 half way through one.
-}
ride : Float -> Float
ride hours =
    1 - abs (2 * (hours - toFloat (floor hours)) - 1)


pose : State -> List ( String, Pose )
pose s =
    let
        -- Counter-clockwise radians since the rest pose. The cannon turns clockwise once an hour.
        cannon =
            -2 * pi * 24 * (s.civil - Model.rest.civil)

        minute =
            cannon * ratio Plan.cannon Plan.minuteWheel

        hour =
            minute * ratio Plan.minutePinion Plan.hourWheel

        idler1 =
            cannon * ratio Plan.cannon Plan.idler

        idler2 =
            idler1 * ratio Plan.idler Plan.idler

        idler3 =
            idler2 * ratio Plan.idler Plan.idler

        zoneMinute =
            idler3 * ratio Plan.idler Plan.zonePinion

        local =
            zoneMinute * ratio Plan.zonePinion Plan.localWheel

        input =
            local * ratio Plan.localPinion Plan.inputWheel

        -- One step of the star for each hour of correction.
        steps =
            s.zone - Model.rest.zone

        mobile =
            steps * 2 * pi / toFloat Plan.starPoints

        ring =
            mobile * ratio Plan.mobileWheel Plan.ringOutside

        teeth train =
            toFloat train.teeth

        carrier =
            (teeth Plan.sun * input + teeth Plan.ringInside * ring) / (teeth Plan.sun + teeth Plan.ringInside)

        planet =
            carrier + (input - carrier) * ratio Plan.sun Plan.planet

        cityArbor =
            mobile * ratio Plan.mobilePinion Plan.cityWheel

        -- The pinion is inside the ring, which therefore turns the same way.
        city =
            cityArbor * -(ratio Plan.cityPinion Plan.cityRing)

        stroke =
            ride steps

        spin at angle =
            Model.turn at angle
    in
    [ ( "astro.coupling-driver", spin Plan.centre cannon )
    , ( "astro.coupling-driven", spin Plan.centre cannon )
    , ( "astro.cannon", spin Plan.centre cannon )
    , ( "astro.hour-wheel", spin Plan.centre hour )
    , ( "astro.minute-wheel", spin Plan.minuteAxis minute )
    , ( "astro.zone-idler-1", spin Plan.idler1Axis idler1 )
    , ( "astro.zone-idler-2", spin Plan.idler2Axis idler2 )
    , ( "astro.zone-idler-3", spin Plan.idler3Axis idler3 )
    , ( "astro.zone-minute", spin Plan.zone zoneMinute )
    , ( "astro.zone-local-wheel", spin Plan.localAxis local )
    , ( "astro.zone-sun", spin Plan.zone input )
    , ( "astro.zone-ring", spin Plan.zone ring )
    , ( "astro.zone-planet", Model.compose (spin Plan.zone carrier) (spin Plan.planetAxis (planet - carrier)) )
    , ( "astro.zone-carrier", spin Plan.zone carrier )
    , ( "astro.zone-mobile", spin Plan.mobileAxis mobile )
    , ( "astro.city-wheel", spin Plan.cityArborAxis cityArbor )
    , ( "astro.disc-city", spin Plan.cityAxis city )

    -- The jumper backs out of the star while the brake and finger swing in.
    , ( "astro.zone-jumper", spin Plan.jumperStud (-0.37 * stroke) )
    , ( "astro.zone-brake", spin Plan.brakeStud (Plan.brakeSwing * stroke) )
    , ( "astro.zone-rocker", spin Plan.rockerStud (Plan.rockerSwing * stroke) )
    ]
