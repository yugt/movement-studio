module Gearing exposing (..)

import Cad.Solid as Solid
import Watch.Cycloid as Cycloid exposing (Cut, full)
import Workshop as W exposing (Point)


type alias Gear =
    { id : String, center : Point, n : Int, cut : Cut, mate : Cut, r : Float, angle : Float }


type alias Pair =
    { input : Gear, output : Gear }



-- Counts follow ETA's 6497 drawings where ST3600 photographs agree. The barrel
-- (132:18), ratchet (57) and crown wheel (36) are counted on the ST3600 itself.


pair id p n phase other q m =
    cutPair id p (full n) phase other q (full m)


cutPair id (( x, y ) as p) driver phase other (( u, v ) as q) driven =
    let
        ( n, m ) =
            ( driver.teeth, driven.teeth )

        line =
            atan2 (v - y) (u - x)

        unit =
            sqrt ((u - x) ^ 2 + (v - y) ^ 2) / toFloat (n + m)

        outputPhase =
            Cycloid.meshPhase { line = line, phase = phase, n = n, m = m }
    in
    Pair (Gear id p n driver driven (unit * toFloat n) phase) (Gear other q m driven driver (unit * toFloat m) outputPhase)


barrel =
    pair "drum" W.barrel 132 0 "centre" W.origin 18


centre =
    pair "centre" W.origin 120 0 "third" W.third 15


third =
    pair "third" W.third 90 0 "fourth" W.fourth 12


fourth =
    pair "fourth" W.fourth 120 0 "escape" W.escape 10


cannon =
    pair "minute" W.minute 36 0 "cannon" W.origin 12


hour =
    pair "hour" W.origin 40 0 "minute" W.minute 10


idler =
    pair "minute" W.minute 36 0 "intermediate" W.intermediate 16


setting =
    pair "intermediate" W.intermediate 16 idler.output.angle "setting" W.setting 16



-- The ratchet's teeth sit low on the wheel, as on the ST3600 and in ETA's
-- 6497 drawings, so the crown wheel's reach further into them.


winding =
    cutPair "ratchet" W.barrel (Cut 57 0.3) W.ratchetRest "crownWheel" W.crown (Cut 36 0.7)


pairs =
    [ barrel, centre, third, fourth, cannon, hour, idler, setting, winding ]


outline g =
    Cycloid.cadOutline g.cut g.mate g.r |> List.map (W.rotate g.angle >> W.add g.center)


wheel g z h r =
    W.plate z h (outline g) [ W.circle g.center r ]



-- A polygonal hole cuts into the journal when fitted without running clearance.


fittedWheel g z h r =
    Solid.Cut (W.plate z h (outline g) []) [ W.disc g.center (z - 0.01) (h + 0.02) r ]
