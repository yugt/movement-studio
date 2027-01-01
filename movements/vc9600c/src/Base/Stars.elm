module Base.Stars exposing (meshes, parts, pivots, pose, wheels)

{-| The two mechanisms behind the star face: the sidereal train to the sky chart and the power reserve.
-}

import Base.Stars.Reserve as Reserve
import Base.Stars.Sidereal as Sidereal
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)


parts : List Part
parts =
    Sidereal.parts ++ Reserve.parts


pose : State -> List ( String, Pose )
pose s =
    Sidereal.pose s ++ Reserve.pose s


pivots : List Pivot
pivots =
    Sidereal.pivots ++ Reserve.pivots


wheels : List Wheel
wheels =
    Sidereal.wheels ++ Reserve.wheels


meshes : List Mesh
meshes =
    Sidereal.meshes ++ Reserve.meshes
