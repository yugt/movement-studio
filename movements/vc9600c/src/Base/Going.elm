module Base.Going exposing (cageAngle, meshes, parts, pivots, pose, roll, rolling, stemPull, wheels, windingRoll)

{-| Going barrel, train to the cage, winding and setting work.
-}

import Base.Going.Barrel as Barrel
import Base.Going.Keyless as Keyless
import Base.Going.Train as Train
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)


cageAngle : Float -> Float
cageAngle =
    Train.cageAngle


rolling : List String
rolling =
    Keyless.rolling


roll : State -> Float
roll =
    Keyless.roll


windingRoll : State -> Float
windingRoll =
    Keyless.windingRoll


stemPull : Float
stemPull =
    Keyless.stemPull


parts : List Part
parts =
    Train.parts ++ Barrel.parts ++ Keyless.parts


pose : State -> List ( String, Pose )
pose s =
    Train.pose s ++ Barrel.pose s ++ Keyless.pose s


pivots : List Pivot
pivots =
    Train.pivots ++ Barrel.pivots ++ Keyless.pivots


wheels : List Wheel
wheels =
    Train.wheels ++ Barrel.wheels ++ Keyless.wheels


meshes : List Mesh
meshes =
    Train.meshes ++ Keyless.meshes
