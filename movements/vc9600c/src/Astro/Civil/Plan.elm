module Astro.Civil.Plan exposing (..)

{-| Numbers of the civil module's works: tooth counts, axes and depths. Teeth of the centre motion work are those
of measurements/architecture.py; the second zone follows the layout of EP4361738A1 with inferred teeth.
-}

import Gear
import Layout


type alias Train =
    { teeth : Int, module_ : Float }



-- Centre: cannon 12, minute wheel 36 and pinion 10, hour wheel 40. Both pairs span 1.92.


cannon : Train
cannon =
    { teeth = 12, module_ = 0.08 }


minuteWheel : Train
minuteWheel =
    { teeth = 36, module_ = 0.08 }


minutePinion : Train
minutePinion =
    { teeth = 10, module_ = 0.0768 }


hourWheel : Train
hourWheel =
    { teeth = 40, module_ = 0.0768 }


hourDrive : Train
hourDrive =
    { teeth = Layout.hourDrive.teeth, module_ = Layout.hourDrive.module_ }



-- Three idlers carry the cannon to the zone minute pinion, turning the same way.


idler : Train
idler =
    { teeth = 36, module_ = 0.08 }


zonePinion : Train
zonePinion =
    cannon



-- Local motion work: 12 / 36 * 10 / 20 = 1 / 6 into the differential's sun.


localWheel : Train
localWheel =
    minuteWheel


localPinion : Train
localPinion =
    { teeth = 10, module_ = 0.128 }


inputWheel : Train
inputWheel =
    { teeth = 20, module_ = 0.128 }



-- Differential: carrier = (12 sun + 36 ring) / 48, so the carrier turns once a day.


sun : Train
sun =
    { teeth = 12, module_ = 0.12 }


planet : Train
planet =
    sun


ringInside : Train
ringInside =
    { teeth = 36, module_ = 0.12 }


ringOutside : Train
ringOutside =
    { teeth = 48, module_ = 0.12 }



-- Correction mobile: a sixth of a turn moves the ring 20 degrees (the hand 15). It drives the city ring at a
-- quarter of its speed through one pair that reverses and a pinion inside the ring's teeth.


mobileWheel : Train
mobileWheel =
    { teeth = 16, module_ = 0.12 }


mobilePinion : Train
mobilePinion =
    { teeth = 16, module_ = 0.128 }


cityWheel : Train
cityWheel =
    mobilePinion


cityPinion : Train
cityPinion =
    { teeth = 16, module_ = 0.1 }


cityRing : Train
cityRing =
    { teeth = 64, module_ = 0.1 }


starPoints : Int
starPoints =
    6



-- Axes


centre : Gear.Point
centre =
    ( 0, 0 )


zone : Gear.Point
zone =
    Layout.zoneAxis


minuteAxis : Gear.Point
minuteAxis =
    Gear.pointAt centre (distance cannon minuteWheel) (degrees 210)


idler1Axis : Gear.Point
idler1Axis =
    crossing centre (distance cannon idler) idler2Axis (distance idler idler) 1


idler2Axis : Gear.Point
idler2Axis =
    ( Tuple.first zone / 2, 0 )


{-| The mirror of idler 1 about the middle of the centre and zone axes.
-}
idler3Axis : Gear.Point
idler3Axis =
    ( Tuple.first zone - Tuple.first idler1Axis, Tuple.second idler1Axis )


localAxis : Gear.Point
localAxis =
    Gear.pointAt zone (distance zonePinion localWheel) (degrees 270)


planetAxis : Gear.Point
planetAxis =
    Gear.pointAt zone (distance sun planet) (degrees 90)


mobileAxis : Gear.Point
mobileAxis =
    Gear.pointAt zone (distance ringOutside mobileWheel) (degrees 35)


{-| The city ring's own axis, 1.1 below the second zone's: fitted to the names in the press picture, which stand
11.6 degrees apart as seen from the zone axis and 15 from here.
-}
cityAxis : Gear.Point
cityAxis =
    ( 9.12, -1.07 )


{-| Inside, the teeth; outside, the edge. Names at 3.91 and 4.74.
-}
cityDiscRadii : { inner : Float, outer : Float }
cityDiscRadii =
    { inner = 3.34, outer = 5.5 }


{-| The arbor of the reversing wheel and the pinion inside the ring.
-}
cityArborAxis : Gear.Point
cityArborAxis =
    crossing cityAxis
        (cityPinion.module_ * toFloat (cityRing.teeth - cityPinion.teeth) / 2)
        mobileAxis
        (distance mobilePinion cityWheel)
        -1


{-| Three posts under the bridges' front that keep the ring true.
-}
cityPosts : List Gear.Point
cityPosts =
    List.map (\a -> Gear.pointAt cityAxis (cityDiscRadii.outer + 0.17) (degrees a)) [ 90, 210, 330 ]


distance : Train -> Train -> Float
distance a b =
    Gear.centreDistance a.module_ a.teeth b.teeth


{-| The point `ra` from `a` and `rb` from `b`, left (1) or right (-1) of the way from `a` to `b`.
-}
crossing : Gear.Point -> Float -> Gear.Point -> Float -> Float -> Gear.Point
crossing ( ax, ay ) ra ( bx, by ) rb side =
    let
        d =
            sqrt ((bx - ax) ^ 2 + (by - ay) ^ 2)

        along =
            (ra * ra - rb * rb + d * d) / (2 * d)

        across =
            side * sqrt (ra * ra - along * along)

        ( ux, uy ) =
            ( (bx - ax) / d, (by - ay) / d )
    in
    ( ax + along * ux - across * uy, ay + along * uy + across * ux )



-- Depth. Back ends of arbors and studs sit in the plate, front ends in the bridges.


arborBack : Float
arborBack =
    8.35


bridgeFront : Float
bridgeFront =
    10.36


type alias Level =
    ( Float, Float )


minuteLevel : Level
minuteLevel =
    ( 8.68, 8.86 )


{-| Also the differential's input wheel and the brake.
-}
hourLevel : Level
hourLevel =
    ( 8.9, 9.08 )


driveLevel : Level
driveLevel =
    ( Layout.hourDrive.from, Layout.hourDrive.to )


ringWeb : Level
ringWeb =
    ( 9.11, 9.17 )


differentialLevel : Level
differentialLevel =
    ( 9.19, 9.37 )


carrierLevel : Level
carrierLevel =
    ( 9.4, 9.52 )


cityLevel : Level
cityLevel =
    ( 9.57, 9.72 )


starLevel : Level
starLevel =
    ( 9.76, 9.93 )


discLevel : Level
discLevel =
    ( 10.46, 10.6 )



-- Correction: star, jumper, brake lever and rocker


star : { tip : Float, root : Float }
star =
    { tip = 1, root = 0.6 }


jumperAngle : Float
jumperAngle =
    degrees 60


jumperStud : Gear.Point
jumperStud =
    ( 14, 3.7 )


brakeStud : Gear.Point
brakeStud =
    ( 11.6, -3 )


rockerStud : Gear.Point
rockerStud =
    ( 13, -4.4 )


springStud : Gear.Point
springStud =
    ( 14.6, 2.4 )


{-| The corrector's button: radius 17.5 towards the corrector at 79 degrees from 12.
-}
rockerButton : Gear.Point
rockerButton =
    Gear.pointAt centre 17.5 (degrees 11)


{-| Turn of the brake lever and the rocker, in radians, at the middle of a corrector stroke.
-}
brakeSwing : Float
brakeSwing =
    0.078


rockerSwing : Float
rockerSwing =
    0.145
