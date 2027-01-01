module Astro.Sun.Plan exposing (..)

{-| Numbers of the sun works: axes, tooth counts, depths. The grooved year wheel is CH719613B1 and its train the
finer tropical one of docs/PATENTS.md; every axis and the other trains are ours (inferred), found by a search for
arrangements in which nothing collides.
-}

import Gear exposing (Point)
import Layout


sun : Point
sun =
    Layout.sunAxis


type alias Level =
    ( Float, Float )



-- Depth. Behind the year wheel: the back levers (l0) and their wheels (l1). In front: p1 to p4.


l0 : Level
l0 =
    ( 8.66, 8.82 )


l1 : Level
l1 =
    ( 8.84, 8.98 )


wheelLevel : Level
wheelLevel =
    ( 9.0, 9.34 )


grooveDepth : Float
grooveDepth =
    0.11


p1 : Level
p1 =
    ( 9.1, 9.34 )


p2 : Level
p2 =
    ( 9.4, 9.54 )


p3 : Level
p3 =
    ( 9.58, 9.72 )


p4 : Level
p4 =
    ( 9.76, 9.9 )


arborBack : Float
arborBack =
    8.45


arborFront : Float
arborFront =
    10.17


bridgeFront : Float
bridgeFront =
    10.36


zodiacRim : Level
zodiacRim =
    ( 10.52, 10.63 )


zodiacDisc : Level
zodiacDisc =
    ( 10.63, 10.73 )


zodiacRadii : { inner : Float, outer : Float }
zodiacRadii =
    { inner = 1.3, outer = 5.9 }



-- Year wheel


yearTeeth : Int
yearTeeth =
    97


yearModule : Float
yearModule =
    0.12


studRadius : Float
studRadius =
    0.7


yearBore : Float
yearBore =
    0.72


fingerRadius : Float
fingerRadius =
    0.13


grooveHalf : Float
grooveHalf =
    0.14



-- Year train


arbor1 : Point
arbor1 =
    ( 2.3504, -3.249 )


day : Point
day =
    ( 3.4819, -6.5509 )


t1 : Point
t1 =
    ( 5.8764, -5.5378 )


t2 : Point
t2 =
    ( 6.5924, -10.4358 )


zodiacA : Point
zodiacA =
    ( -4.2779, -5.1732 )


zodiacB : Point
zodiacB =
    ( -3.0917, -4.3569 )



-- Sun ring train: 32 on the first arbor, two idlers of 44, 12 on the shaft.


sunModule : Float
sunModule =
    0.12


sunIdler1 : Point
sunIdler1 =
    ( 3.3762, -7.6921 )


sunIdler2 : Point
sunIdler2 =
    ( 3.0689, -12.9632 )


sunShaft : Point
sunShaft =
    ( 5.5627, -15.215 )



-- Levers. The front pair (equation and height) share one pivot.


frontPivot : Point
frontPivot =
    ( -7.5, -10.12 )


equationFinger : Point
equationFinger =
    ( -2.4083, -6.6182 )


heightFinger : Point
heightFinger =
    ( -0.6453, -12.2232 )


{-| A lever behind the wheel and its train to one ring: sector on the lever, pinion `a` with wheel on its arbor,
pinion `b` with chain wheel, one idler, shaft.
-}
type alias BackTrain =
    { name : String
    , pivot : Point
    , finger : Point
    , a : Point
    , b : Point
    , idler : Point
    , shaft : Point
    , sector : Int
    , pinionA : Int
    , wheel : Int
    , pinionB : Int
    , moduleSector : Float
    , moduleWheel : Float
    }


dayLength : BackTrain
dayLength =
    { name = "day-length"
    , pivot = ( -6.764, -6.2809 )
    , finger = ( -0.6217, -5.4613 )
    , a = ( -10.3572, -10.0398 )
    , b = ( -9.8851, -7.748 )
    , idler = ( -12.2756, -7.5343 )
    , shaft = ( -14.6135, -6.9919 )
    , sector = 150
    , pinionA = 10
    , wheel = 64
    , pinionB = 8
    , moduleSector = 0.065
    , moduleWheel = 0.065
    }


sunrise : BackTrain
sunrise =
    { name = "sunrise"
    , pivot = ( 7.2791, -9.9051 )
    , finger = ( 0.3053, -8.5494 )
    , a = ( 10.0426, -5.8891 )
    , b = ( 12.465, -6.6363 )
    , idler = ( 11.8231, -8.9489 )
    , shaft = ( 14.0525, -8.0602 )
    , sector = 120
    , pinionA = 10
    , wheel = 70
    , pinionB = 8
    , moduleSector = 0.075
    , moduleWheel = 0.065
    }


sunset : BackTrain
sunset =
    { name = "sunset"
    , pivot = ( -6.7242, -9.3069 )
    , finger = ( -1.7394, -12.686 )
    , a = ( -5.1468, -13.9197 )
    , b = ( -6.8401, -12.0331 )
    , idler = ( -9.238, -11.9329 )
    , shaft = ( -8.0854, -14.038 )
    , sector = 120
    , pinionA = 10
    , wheel = 70
    , pinionB = 8
    , moduleSector = 0.075
    , moduleWheel = 0.065
    }


chainModule : Float
chainModule =
    0.15


chainPinion : Int
chainPinion =
    12


chainIdler : Int
chainIdler =
    20



-- Rings. Internal teeth; each is turned by a pinion of 12 and kept true by two more on studs.


ringTeeth : Int
ringTeeth =
    192


ringModule : Float
ringModule =
    0.18


ringOuter : Float
ringOuter =
    17.9


ringPinion : Int
ringPinion =
    12


{-| Where the ring pinions' axes stand from the centre.
-}
ringAxis : Float
ringAxis =
    Gear.centreDistance ringModule ringTeeth 0 - Gear.centreDistance ringModule ringPinion 0


riseLevel : Level
riseLevel =
    ( 10.58, 10.65 )


setLevel : Level
setLevel =
    ( 10.67, 10.74 )


dayLevel : Level
dayLevel =
    ( 10.76, 10.83 )


sunLevel : Level
sunLevel =
    ( 10.85, 10.92 )


{-| Where a ring of the front is joined to its toothed carrier: a lug at `radius` from the centre, `bearing`
degrees clockwise from the ring's own zero, swinging from `least` to `most` degrees from rest through the year.
The radii pass outside the carriers above; the bearings keep the lugs out of each other's sweep.
-}
type alias Lug =
    { bearing : Float, radius : Float, least : Float, most : Float }


lugs : { sunrise : Lug, sunset : Lug, dayLength : Lug }
lugs =
    { sunrise = { bearing = 10, radius = 18.3, least = -17.3, most = 36.6 }
    , sunset = { bearing = 4, radius = 18.3, least = -37.6, most = 18 }
    , dayLength = { bearing = 0, radius = 18.78, least = -72.7, most = 34.9 }
    }


{-| The sun ring turns right round, so its three lugs run inside every other ring, beside the dial.
-}
sunLugs : { bearings : List Float, inner : Float, outer : Float }
sunLugs =
    { bearings = [ 0, 120, 240 ], inner = 17.21, outer = 17.25 }
