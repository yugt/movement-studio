module Base.Tourbillon.Geometry exposing (..)

{-| Numbers of the tourbillon. Positions are in the cage's rest pose, which is also the model's.
Nothing here is published except the rate; sizes are read from the photographs or inferred.
-}

import Gear exposing (Point)
import Layout
import Watch.Club as Club
import Watch.Lever as Lever


axis : Point
axis =
    Layout.tourbillonAxis


{-| A point given from the cage axis.
-}
at : Float -> Float -> Point
at x y =
    ( Tuple.first axis + x, Tuple.second axis + y )


{-| Balance, lever and escape wheel stand on one line, pointing to 6 o'clock at rest.
-}
line : Float
line =
    3 * pi / 2


along : Float -> Point
along distance =
    Gear.pointAt axis distance line


escapeDistance : Float
escapeDistance =
    3.1



-- Escapement: the proportions of the shared club-tooth lever, scaled so that balance to escape is escapeDistance.


escapeRadius : Float
escapeRadius =
    escapeDistance / (1.585 + 1.149)


palletSpacing : Float
palletSpacing =
    1.149 * escapeRadius


balanceSpacing : Float
balanceSpacing =
    escapeDistance - palletSpacing


palletAxis : Point
palletAxis =
    along balanceSpacing


escapeAxis : Point
escapeAxis =
    along escapeDistance


club : Club.Wheel
club =
    Club.wheel { spacing = palletSpacing, radius = escapeRadius, stoneLength = 0.366 * escapeRadius }


linkage : Lever.Linkage
linkage =
    { distance = balanceSpacing, lift = degrees 44, reference = Club.reference, advance = Club.advance club }


amplitude : Float
amplitude =
    degrees 270


{-| Half-swings a second: 21,600 an hour.
-}
beatsPerSecond : Float
beatsPerSecond =
    6


rollerRadius : Float
rollerRadius =
    Lever.rollerRadius linkage


pinRadius : Float
pinRadius =
    0.04


sample : Float -> Lever.Sample
sample seconds =
    Lever.sample linkage amplitude (beatsPerSecond * seconds)


start : Lever.Sample
start =
    sample 0



-- Trains


fixedTeeth : Int
fixedTeeth =
    72


escapePinionLeaves : Int
escapePinionLeaves =
    6


{-| The fixed wheel and escape pinion: set by the distance from the cage axis to the escape axis.
-}
fixedModule : Float
fixedModule =
    2 * escapeDistance / toFloat (fixedTeeth + escapePinionLeaves)


cagePinionLeaves : Int
cagePinionLeaves =
    12


cagePinionModule : Float
cagePinionModule =
    0.13


driveTeeth : Int
driveTeeth =
    100



-- Depth bands (back face of each part, thickness)


type alias Band =
    { z : Float, h : Float }


band : Float -> Float -> Band
band from to =
    { z = from, h = to - from }


drive : Band
drive =
    band Layout.cageDriveZ.from Layout.cageDriveZ.to


{-| Maltese cross: the back plate of the cage, just clear of the coupling wheels in the drive's plane.
-}
cross : Band
cross =
    band 2.15 2.45


spring : Band
spring =
    band 2.52 2.64


balance : Band
balance =
    band 2.7 2.92


roller : Band
roller =
    band 2.98 3.08


leverCock : Band
leverCock =
    band 3.02 3.14


lever : Band
lever =
    band 3.22 3.38


wheelPlane : Band
wheelPlane =
    band 3.24 3.36


frontPlate : Band
frontPlate =
    band 3.55 3.8


fixedWheel : Band
fixedWheel =
    band 3.92 4.12


{-| Holds the fixed wheel from in front; it ends below the third wheel.
-}
fixedCock : Band
fixedCock =
    band 4.12 4.28


cagePinion : Band
cagePinion =
    band Layout.cagePinionZ.from 4.88


{-| Back face of the main plate, which carries the fixed wheel's cock.
-}
plateBack : Float
plateBack =
    5


pillarRadius : Float
pillarRadius =
    4.35


balanceRadius : Float
balanceRadius =
    3.3



-- Hairspring: an Archimedean coil to a stud on the cross; no curb pins, the balance is set by its weights.


studAngle : Float
studAngle =
    degrees 100


studRadius : Float
studRadius =
    1.95


springTurns : Float
springTurns =
    11


springStart : Float
springStart =
    studAngle + 2 * pi * springTurns


springInner : Float
springInner =
    0.45


springOuter : Float
springOuter =
    1.72


springBend : Float
springBend =
    1.2


springTerminal : Float
springTerminal =
    studAngle + 0.3
