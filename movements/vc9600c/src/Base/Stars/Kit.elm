module Base.Stars.Kit exposing (Gearing, arbor, part, phased, pinion, polar, spur, wheel)

{-| What the sidereal train and the power reserve share.
-}

import Cad.Solid exposing (Solid)
import Gear exposing (Point)
import Model exposing (Evidence, Part, Wheel)


type alias Gearing =
    { id : String, arbor : String, at : Point, teeth : Int, module_ : Float, z : Float, height : Float, phase : Float }


polar : Float -> Float -> Point
polar radius degrees_ =
    Gear.pointAt ( 0, 0 ) radius (degrees degrees_)


{-| `driven` with its teeth in the gaps of `driver`.
-}
phased : Gearing -> Gearing -> Gearing
phased driver driven =
    { driven | phase = Gear.meshPhase { at = driver.at, teeth = driver.teeth, phase = driver.phase } { at = driven.at, teeth = driven.teeth } }


wheel : Float -> Int -> Gearing -> Solid
wheel bore arms g =
    Gear.wheel { at = g.at, z = g.z, height = g.height, teeth = g.teeth, module_ = g.module_, phase = g.phase, bore = bore, arms = arms }


pinion : Float -> Gearing -> Solid
pinion bore g =
    Gear.pinion { at = g.at, z = g.z, height = g.height, leaves = g.teeth, module_ = g.module_, phase = g.phase, bore = bore }


{-| A plain arbor of `radius` between two depths.
-}
arbor : Point -> Float -> ( Float, Float ) -> Solid
arbor at radius ( from, to ) =
    Gear.disc { at = at, z = from, height = to - from, radius = radius, bore = 0 }


part : String -> String -> Int -> Int -> Evidence -> String -> Solid -> Part
part id name color level evidence source solid =
    { id = id, name = name, group = "Base.Stars", solid = solid, color = color, level = level, evidence = evidence, source = source }


spur : Gearing -> Wheel
spur g =
    { id = g.id, arbor = g.arbor, x = Tuple.first g.at, y = Tuple.second g.at, teeth = g.teeth, module_ = g.module_, z = g.z, height = g.height }
