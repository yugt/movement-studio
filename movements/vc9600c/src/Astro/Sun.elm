module Astro.Sun exposing (arbors, meshes, parts, pivots, pose, wheels)

{-| The sun works of the module: tropical train, grooved year wheel, five levers, the pipes of the four needles
and the Earth, four rings round the dial and the zodiac disc. Numbers are in `Astro.Sun.Plan`, the grooves in
`Astro.Sun.Cam`, what is shown in `Astro.Sun.Motion`, the solids in `Astro.Sun.Parts`.
-}

import Astro.Sun.Parts as Parts
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)


{-| The pipes under the sun counter: outside radius, bore (0 for the Earth's pin) and front end, for the hands.
-}
arbors : List { name : String, radius : Float, bore : Float, top : Float }
arbors =
    Parts.pipes


parts : List Part
parts =
    Parts.parts


pose : State -> List ( String, Pose )
pose =
    Parts.pose


pivots : List Pivot
pivots =
    Parts.pivots


wheels : List Wheel
wheels =
    Parts.wheels


meshes : List Mesh
meshes =
    Parts.meshes
