module Exterior.Case exposing (meshes, parts, pivots, pose, wheels)

{-| The case and everything fixed to or through it. See Case/\*.elm.
-}

import Exterior.Case.Controls as Controls
import Exterior.Case.Lugs as Lugs
import Exterior.Case.Shell as Shell
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)


parts : List Part
parts =
    Shell.parts ++ Controls.parts ++ Lugs.parts


pose : State -> List ( String, Pose )
pose =
    Controls.pose


pivots : List Pivot
pivots =
    []


wheels : List Wheel
wheels =
    []


meshes : List Mesh
meshes =
    []
