module Base.Strike exposing (blows, duration, items, meshes, parts, pivots, pose, wheels)

{-| The Westminster minute repeater. See docs/STRIKE.md and Strike/\*.elm.
-}

import Base.Strike.Geometry as Geometry exposing (Item, layer, shaft)
import Base.Strike.Hammers as Hammers
import Base.Strike.Kinematics as Kinematics
import Base.Strike.Pieces as Pieces
import Base.Strike.Racks as Racks
import Base.Strike.Train as Train
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)


blows : Kinematics.Request a -> List Kinematics.Blow
blows =
    Kinematics.blows


duration : Kinematics.Request a -> Float
duration =
    Kinematics.duration


items : List Item
items =
    Train.items
        ++ Pieces.items Racks.phases.quarter Racks.phases.minute
        ++ Racks.items
        ++ Hammers.items


parts : List Part
parts =
    List.map .part items


pose : State -> List ( String, Pose )
pose state =
    List.filterMap (\i -> Maybe.map (\f -> ( i.part.id, f state )) i.pose) items


pivots : List Pivot
pivots =
    Train.pivotList ++ Pieces.pivotList ++ Racks.pivotList ++ Hammers.pivotList


{-| The toothings on the shaft and the sectors that drive them, then the train.
-}
wheels : List Wheel
wheels =
    let
        ( x, y ) =
            shaft

        on id ( u, v ) teeth module_ i =
            Wheel ("strike_" ++ id) ("strike_" ++ id) u v teeth module_ (layer i).z 0.15
    in
    [ on "quarter_toothing" ( x, y ) 24 0.1 5
    , on "quarter_sector" Racks.quarterFeeler.axis 172 0.1 5
    , on "minute_toothing" ( x, y ) 24 0.1 7
    , on "minute_sector" Racks.minuteFeeler.axis 144 0.1 7
    , on "winding_pinion" ( x, y ) 18 0.12 9
    , on "winding_sector" Racks.leverAxis 147 0.12 9
    ]
        ++ Train.wheels


meshes : List Mesh
meshes =
    [ ( "strike_quarter_sector", "strike_quarter_toothing" )
    , ( "strike_minute_sector", "strike_minute_toothing" )
    , ( "strike_winding_sector", "strike_winding_pinion" )
    ]
        ++ Train.meshes
