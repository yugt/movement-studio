module Base.Chrono exposing (meshes, parts, pivots, pose, wheels)

{-| Split-seconds chronograph with two column wheels and the split isolator, in the band behind the train bridge.
`Base.Chrono.Logic` maps `State` to its states; the split work follows CH720106B1, the rest is inferred.
-}

import Base.Chrono.Controls as Controls
import Base.Chrono.Drive as Drive
import Base.Chrono.Split as Split
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)


parts : List Part
parts =
    Drive.parts ++ Split.parts ++ Controls.parts


pose : State -> List ( String, Pose )
pose s =
    Drive.pose s ++ Split.pose s ++ Controls.pose s


pivots : List Pivot
pivots =
    Drive.pivots ++ Split.pivots ++ Controls.pivots


wheels : List Wheel
wheels =
    Drive.wheels


meshes : List Mesh
meshes =
    Drive.meshes
