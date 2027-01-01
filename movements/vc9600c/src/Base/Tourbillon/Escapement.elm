module Base.Tourbillon.Escapement exposing (balance, bankingPins, escape, forkLoop, lever, parts, pin, spring, springRig, stoneLoop, toothLoop)

{-| Balance, hairspring, Swiss lever and escape wheel, all carried by the cage.
The outlines are in their own frames so that the tests measure the very shapes that are cut.
-}

import Base.Tourbillon.Geometry as G
import Base.Tourbillon.Part exposing (inferred, photo)
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Model exposing (Part)
import Watch.Club as Club
import Watch.Spiral as Spiral


rotate : Float -> Point -> Point
rotate a ( x, y ) =
    ( x * cos a - y * sin a, x * sin a + y * cos a )


add : Point -> Point -> Point
add ( x, y ) ( u, v ) =
    ( x + u, y + v )


cylinder : Point -> G.Band -> Float -> Float -> Solid
cylinder at b radius bore =
    Gear.disc { at = at, z = b.z, height = b.h, radius = radius, bore = bore }



-- Lever. Its frame: pallet axis at the origin, escape axis towards +x, balance towards -x.


{-| The fork with its notch, and the two arms behind the stones.
-}
forkLoop : List Point
forkLoop =
    [ ( 0.1, -0.82 ), ( 0.1, -0.2 ), ( 0.13, 0 ), ( 0.1, 0.2 ), ( 0.1, 1 ), ( -0.22, 1 ), ( -0.22, 0.2 ), ( -1.2, 0.11 ), ( -1.36, 0.2 ), ( -1.52, 0.19 ), ( -1.52, 0.15 ), ( -1.46, 0.055 ), ( -1.38, 0.055 ), ( -1.38, -0.055 ), ( -1.46, -0.055 ), ( -1.52, -0.15 ), ( -1.52, -0.19 ), ( -1.36, -0.2 ), ( -1.2, -0.11 ), ( -0.22, -0.2 ), ( -0.22, -0.82 ) ]


stoneLoop : Float -> List Point
stoneLoop side =
    Club.pallet G.club side


{-| Lever frame to the model, at the rest angle of the fork.
-}
fromLever : Point -> Point
fromLever p =
    add G.palletAxis (rotate (G.line + G.start.fork) p)


leverBody : Solid
leverBody =
    let
        b =
            G.lever

        stone side =
            Prism { outline = List.map fromLever (stoneLoop side), holes = [], zMin = b.z - 0.01, height = b.h + 0.02 }
    in
    Gear.union
        [ Cut (Gear.plate { outline = List.map fromLever forkLoop, holes = [], bores = [], z = b.z, height = b.h }) [ stone -1, stone 1 ]
        , Gear.arbor G.palletAxis G.leverCock.z [ ( G.leverCock.h, 0.07 ), ( G.frontPlate.z - 3.14, 0.14 ), ( 0.17, 0.07 ) ]
        ]


pallet : Float -> Solid
pallet side =
    Prism { outline = List.map fromLever (stoneLoop side), holes = [], zMin = G.lever.z, height = G.lever.h }



-- Escape wheel. Its frame: its axis at the origin, a tooth heel towards +x.


{-| Club teeth with hooked backs, in the proportions of the shared club-tooth study.
-}
toothLoop : List Point
toothLoop =
    let
        p scale deg =
            Gear.pointAt ( 0, 0 ) (G.escapeRadius * scale) (degrees deg)

        tooth i =
            let
                turn =
                    rotate (degrees (24 * toFloat i))
            in
            List.map turn
                (p 1 0
                    :: Gear.bezier 6 (p 0.985 -0.21) (p 0.945 -1.35) (p 0.86 1.88) (p 0.803 8.77)
                    ++ List.drop 1 (Gear.bezier 4 (p 0.803 8.77) (p 0.796 17.5) (p 0.796 21.6) (p 0.82 23.6))
                    ++ [ p 0.86 24.2, p 0.973 19.2 ]
                )
    in
    List.concatMap tooth (List.range 0 14)


escapeArbor : Solid
escapeArbor =
    let
        turned p =
            add G.escapeAxis (rotate (G.line + G.start.escape) p)

        window i =
            let
                from =
                    degrees (72 * toFloat i) + 0.16

                arc r =
                    List.map (\k -> turned (Gear.pointAt ( 0, 0 ) (r * G.escapeRadius) (from + (degrees 72 - 0.32) * toFloat k / 6))) (List.range 0 6)
            in
            arc 0.3 ++ List.reverse (arc 0.6)
    in
    Gear.union
        [ Gear.plate { outline = List.map turned toothLoop, holes = List.map window (List.range 0 4), bores = [], z = G.wheelPlane.z, height = G.wheelPlane.h }
        , Gear.arbor G.escapeAxis G.leverCock.z [ ( G.leverCock.h, 0.07 ), ( G.frontPlate.z - 3.14, 0.14 ), ( 4.1 - G.frontPlate.z, 0.07 ) ]
        , Gear.pinion
            { at = G.escapeAxis
            , z = G.fixedWheel.z
            , height = 0.18
            , leaves = G.escapePinionLeaves
            , module_ = G.fixedModule
            , phase = Gear.meshPhase { at = G.axis, teeth = G.fixedTeeth, phase = 0 } { at = G.escapeAxis, teeth = G.escapePinionLeaves }
            , bore = 0.06
            }
        ]


{-| The steel lever cock under the balance, on two feet that stand on the front cage bridge.
-}
leverCock : Solid
leverCock =
    let
        b =
            G.leverCock

        feet =
            [ G.at 1.55 -2.2, G.at -1.55 -2.2 ]

        body =
            Gear.plate
                { outline = List.map (\( x, y ) -> G.at x y) [ ( -0.35, -1.45 ), ( 0.35, -1.45 ), ( 1.8, -1.95 ), ( 1.8, -2.45 ), ( 0.4, -3.45 ), ( -0.4, -3.45 ), ( -1.8, -2.45 ), ( -1.8, -1.95 ) ]
                , holes = []
                , bores = [ ( G.palletAxis, 0.2 ), ( G.escapeAxis, 0.2 ) ]
                , z = b.z
                , height = b.h
                }

        foot at =
            cylinder at (G.band b.z G.frontPlate.z) 0.2 0

        tapped at =
            cylinder at (G.band 3.35 (G.frontPlate.z + 0.01)) 0.07 0
    in
    Cut (Fuse (body :: List.map foot feet)) (List.map tapped feet)


bankingAxes : List Point
bankingAxes =
    -- Each touches the fork at one end of its 5 degree swing.
    List.map (\y -> add G.palletAxis (rotate G.line ( -0.9, y ))) [ 0.28, -0.28 ]



-- Balance, modelled at the rest pose: at the end of a swing, so its angle is -amplitude.


impulsePin : Point
impulsePin =
    Gear.pointAt G.axis G.rollerRadius (G.line + G.start.balance)


balanceStaff : Solid
balanceStaff =
    Gear.arbor G.axis
        2.2
        [ ( 0.25, 0.08 ), ( 0.03, 0.16 ), ( 0.18, 0.2 ), ( 0.04, 0.16 ), ( 0.22, 0.2 ), ( 0.06, 0.3 ), ( 0.1, 0.14 ), ( 0.47, 0.1 ), ( 0.17, 0.08 ) ]


spokeAngles : List Float
spokeAngles =
    List.map (\i -> degrees (45 + 90 * toFloat i)) (List.range 0 3)


silicon : Solid
silicon =
    let
        window a =
            let
                arc r =
                    let
                        inset =
                            asin (0.14 / r)
                    in
                    List.map (\k -> Gear.pointAt G.axis r (a + inset + (pi / 2 - 2 * inset) * toFloat k / 10)) (List.range 0 10)
            in
            Prism { outline = arc 0.55 ++ List.reverse (arc 2.65), holes = [], zMin = G.balance.z - 0.01, height = G.balance.h + 0.02 }
    in
    Cut (cylinder G.axis G.balance 2.95 0.2) (List.map window spokeAngles)


weightAxes : List Point
weightAxes =
    List.map (Gear.pointAt G.axis 3.05) spokeAngles


rim : Solid
rim =
    Cut (cylinder G.axis G.balance G.balanceRadius 2.95)
        (List.map (\p -> cylinder p (G.band (G.balance.z - 0.01) 2.9) 0.08 0) weightAxes)


weight : Point -> Solid
weight at =
    Gear.screw { at = at, z = G.balance.z, side = -1, head = 0.24, shank = 0.08, length = 0.2, slot = 0.3 }



-- Hairspring


ribbon : { left : List Point, right : List Point }
ribbon =
    Spiral.edges
        { inner = G.springInner
        , outer = G.springOuter
        , start = G.springStart
        , studAngle = G.studAngle
        , stud = G.studRadius
        , regulator = G.springTerminal
        , curb = G.studRadius
        , bend = G.springBend
        , transition = Spiral.Smooth
        , tangent = Spiral.Centered
        , halfWidth = 0.015
        , steps = round (G.springTurns * 48)
        }


{-| The constants of shared/renderer/hairspring.js. The coil is modelled unwound at equilibrium;
the angle to give `flex` is the balance's angle from equilibrium, about the cage axis.
-}
springRig : { inner : Float, outer : Float, start : Float, curb : Float, active : Float, sweep : Float, bend : Float, direction : Float }
springRig =
    { inner = G.springInner
    , outer = G.springOuter
    , start = G.springStart
    , curb = G.studRadius
    , active = G.springStart - G.springTerminal
    , sweep = G.springStart - G.studAngle
    , bend = G.springBend
    , direction = -1
    }


hairspring : Solid
hairspring =
    let
        moved =
            List.map (add G.axis)
    in
    Ribbon { outer = moved ribbon.left, inner = moved ribbon.right, zMin = G.spring.z, height = G.spring.h }


jewel : Point -> G.Band -> Float -> Float -> Int -> Solid
jewel at b radius bore side =
    Gear.jewel { at = at, z = b.z, height = b.h, radius = radius, bore = bore, side = side }


{-| Carried by the cage and still within it.
-}
parts : List Part
parts =
    [ inferred "balance-jewel-back" "Rear balance jewel" Finish.ruby 2 (jewel G.axis (G.band 2.2 2.45) 0.22 0.08 -1)
    , inferred "balance-jewel-front" "Front balance jewel" Finish.ruby 10 (jewel G.axis (G.band 3.55 3.8) 0.22 0.08 1)
    , inferred "stud" "Hairspring stud" Finish.steel 4 (cylinder (Gear.pointAt G.axis G.studRadius G.studAngle) (G.band 2.45 G.spring.z) 0.09 0)
    , inferred "lever-cock" "Lever and escape wheel cock" Finish.steel 7 leverCock
    , inferred "pallet-jewel-back" "Rear pallet jewel" Finish.ruby 7 (jewel G.palletAxis G.leverCock 0.2 0.07 -1)
    , inferred "pallet-jewel-front" "Front pallet jewel" Finish.ruby 10 (jewel G.palletAxis (G.band 3.55 3.75) 0.22 0.07 1)
    , inferred "escape-jewel-back" "Rear escape wheel jewel" Finish.ruby 7 (jewel G.escapeAxis G.leverCock 0.2 0.07 -1)
    , inferred "escape-jewel-front" "Front escape wheel jewel" Finish.ruby 10 (jewel G.escapeAxis (G.band 3.55 3.75) 0.22 0.07 1)
    ]


bankingPins : List Part
bankingPins =
    List.indexedMap (\i p -> inferred ("banking-pin-" ++ String.fromInt (i + 1)) "Banking pin" Finish.steel 9 (cylinder p (G.band G.lever.z G.frontPlate.z) 0.06 0)) bankingAxes


balance : List Part
balance =
    [ inferred "staff" "Balance staff" Finish.steel 6 balanceStaff
    , inferred "collet" "Hairspring collet" Finish.brushedGold 5 (cylinder G.axis (G.band 2.48 2.66) 0.434 0.2)
    , photo "balance" "Silicon balance" Finish.silicon 6 silicon
    , photo "balance-rim" "Gold balance rim" Finish.gold 6 rim
    , inferred "roller" "Roller table" Finish.steel 8 (cylinder G.axis G.roller 0.45 0.14)
    , inferred "impulse-pin" "Impulse jewel" Finish.ruby 9 (cylinder impulsePin (G.band (G.roller.z + G.roller.h) 3.36) G.pinRadius 0)
    ]
        ++ List.indexedMap (\i p -> photo ("balance-weight-" ++ String.fromInt (i + 1)) "Balance weight" Finish.gold 5 (weight p)) weightAxes


pin : Point
pin =
    impulsePin


spring : List Part
spring =
    [ photo "hairspring" "Hairspring" Finish.steel 4 hairspring ]


lever : List Part
lever =
    [ inferred "fork" "Pallet fork and staff" Finish.steel 9 leverBody
    , inferred "pallet-entry" "Entry pallet stone" Finish.ruby 9 (pallet -1)
    , inferred "pallet-exit" "Exit pallet stone" Finish.ruby 9 (pallet 1)
    ]


escape : List Part
escape =
    [ photo "escape-wheel" "Escape wheel, 15 teeth, and pinion of 6" Finish.steel 9 escapeArbor ]
