module Exterior.Front exposing (layout, meshes, parts, pivots, pose, wheels)

{-| The civil face. Its parts sit between the back of the dial and the front crystal; the discs seen through
the windows are described in Exterior.Discs and built by the Astro modules.

The hands and the Earth ride on arbors of the modules that drive them, so no pivots are declared here.

-}

import Exterior.Front.Dial as Dial
import Exterior.Front.Hands as Hands
import Exterior.Front.Shape exposing (Piece)
import Exterior.Front.Sun as Sun
import Json.Encode as E
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)
import Show


pieces : List Piece
pieces =
    Dial.pieces ++ Sun.pieces ++ Hands.pieces


parts : List Part
parts =
    List.map .part pieces


pose : State -> List ( String, Pose )
pose s =
    let
        posed piece =
            Maybe.map
                (\( axis, angle ) ->
                    ( piece.part.id, Model.turn axis (Show.front (angle s - angle Model.rest)) )
                )
                piece.motion
    in
    List.filterMap posed pieces


{-| For the prints: the dial's apertures, and axis and angle at `Model.rest` of every moving part.
-}
layout : E.Value
layout =
    let
        one piece =
            Maybe.map
                (\( ( x, y ), angle ) ->
                    ( piece.part.id
                    , E.object [ ( "x", E.float x ), ( "y", E.float y ), ( "rest", E.float (angle Model.rest) ) ]
                    )
                )
                piece.motion
    in
    E.object [ ( "dial", Dial.encode ), ( "moving", E.object (List.filterMap one pieces) ) ]


pivots : List Pivot
pivots =
    []


wheels : List Wheel
wheels =
    []


meshes : List Mesh
meshes =
    []
