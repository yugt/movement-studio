module Frame exposing (fits, parts, pose, studies)

{-| What holds the movement together and in its case: the main plate with the
openings each module asks for in its `seats`, the dial feet and their screws,
the pillars of the calendar module's plate and the movement holder ring.
Bridges, cocks and their jewels stay with the module whose arbors they carry.
-}

import Cad.Solid exposing (Solid(..))
import Calendar
import Frame.Places as Places
import Going
import Keyless
import Kit exposing (Point, span)
import Layout
import Part exposing (Finish(..), Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State)
import Strike


plateZ : Layout.Span
plateZ =
    span 7.3 8.1


{-| The plate ends inside the holder ring, which fills out to the mid-case.
-}
plateRadius : Float
plateRadius =
    18


caseRadius : Float
caseRadius =
    18.6


{-| The moon's tube turns in a jewel of the main plate, and the date hand's
shaft inside the tube.
-}
moonJewel : { at : Point, radius : Float, hole : Float }
moonJewel =
    { at = ( Layout.moon.x, Layout.moon.y ), radius = 0.45, hole = 0.247 }


plate : Solid
plate =
    Cut (Kit.disc ( 0, 0 ) plateZ plateRadius)
        (Going.seats
            ++ Strike.seats
            ++ Calendar.seats
            ++ Keyless.seats
            ++ Kit.drill plateZ
                (List.map (\p -> ( p, Places.footRadius + 0.005 )) Places.timeFeet
                    ++ List.map (\p -> ( p, Places.screwShank )) (Places.pillars ++ Places.holder)
                )
        )


{-| A C open at nine o'clock, where the mode slide's link reaches the rim.
-}
holderRing : Solid
holderRing =
    Cut (Kit.tube ( 0, 0 ) plateZ caseRadius plateRadius)
        (Kit.prism (span 7.2 8.2)
            { outline = ( 0, 0 ) :: List.map (\a -> Kit.polar ( 0, 0 ) 22 (degrees a)) [ 168, 180, 194, 208 ], windows = [], holes = [] }
            :: Kit.drill plateZ (List.map (\p -> ( p, Places.screwShank )) Places.holder)
        )


{-| A dial's foot: a pin from the dial's underside through its plate, bored at
the far end for the screw that draws it down. `bore` is the screw's reach.
-}
foot : Layout.Span -> Layout.Span -> Solid
foot z bore =
    Cut (Kit.disc ( 0, 0 ) z Places.footRadius) [ Kit.disc ( 0, 0 ) bore Places.screwShank ]


pillar : Solid
pillar =
    Cut (Kit.disc ( 0, 0 ) (span 3.2 plateZ.low) Places.pillarRadius)
        [ Kit.disc ( 0, 0 ) (span 3.1 3.6) Places.screwShank
        , Kit.disc ( 0, 0 ) (span 6.9 7.4) Places.screwShank
        ]


screw : Float -> Float -> Solid
screw head length =
    Kit.screw { head = head, headHeight = 0.22, shank = Places.screwShank, length = length }


footScrew : Solid
footScrew =
    screw 0.6 0.4


{-| Through the plate into a pillar.
-}
plateScrew : Solid
plateScrew =
    screw 0.6 1.2


{-| Through the calendar plate into a pillar.
-}
underScrew : Solid
underScrew =
    screw 0.6 0.75


holderScrew : Solid
holderScrew =
    screw 0.45 0.6


ours : String -> Part.Evidence
ours =
    Part.inferred


{-| A screw with its head on the face at `z`, `up` for the time side.
-}
screwAt : String -> String -> Solid -> Bool -> Float -> Int -> Point -> Part
screwAt id name solid up z i ( x, y ) =
    Part.new { id = id ++ "-" ++ String.fromInt (i + 1), name = name, finish = Steel, evidence = ours "place and size" } solid
        |> Part.at (Kit.facing { up = up, turn = toFloat i * 2.3 } ( x, y, z ))


dialFeet : { side : String, name : String, places : List Point, z : Layout.Span, bore : Layout.Span, face : Float, up : Bool } -> List Part
dialFeet o =
    List.concat
        (List.indexedMap
            (\i (( x, y ) as p) ->
                [ screwAt ("dial-screw-" ++ o.side) (o.name ++ " dial foot screw") footScrew o.up o.face i p
                    |> Part.step ("dial-" ++ o.side)
                , Part.new { id = "dial-foot-" ++ o.side ++ "-" ++ String.fromInt (i + 1), name = o.name ++ " dial foot", finish = Steel, evidence = ours "every dial stands on feet; these places are ours" }
                    (foot o.z o.bore)
                    |> Part.at (Pose.move x y 0)
                    |> Part.step ("dial-" ++ o.side)
                ]
            )
            o.places
        )


parts : List Part
parts =
    dialFeet { side = "time", name = "Time", places = Places.timeFeet, z = span plateZ.low Layout.height, bore = span 7.2 7.75, face = plateZ.low, up = False }
        ++ dialFeet { side = "calendar", name = "Calendar", places = Places.calendarFeet, z = span 0 3.2, bore = span 2.7 3.3, face = 3.2, up = True }
        ++ List.indexedMap (screwAt "calendar-plate-screw" "Calendar plate screw" underScrew False 2.85) Places.pillars
        ++ List.indexedMap
            (\i ( x, y ) ->
                Part.new { id = "plate-pillar-" ++ String.fromInt (i + 1), name = "Calendar plate pillar", finish = Nickel, evidence = ours "place and size" } pillar
                    |> Part.at (Pose.move x y 0)
            )
            Places.pillars
        ++ List.indexedMap (screwAt "pillar-screw" "Pillar screw" plateScrew True plateZ.high) Places.pillars
        ++ List.indexedMap (screwAt "holder-screw" "Movement holder screw" holderScrew True plateZ.high) Places.holder
        ++ [ Part.new { id = "movement-holder", name = "Movement holder ring", finish = Nickel, evidence = ours "fills the 0.6 mm between plate and mid-case; form ours" } holderRing
           , Part.new { id = "jewel-moon", name = "Moon tube jewel", finish = Ruby, evidence = ours "size" }
                (Kit.jewel { radius = moonJewel.radius, hole = moonJewel.hole, z = plateZ })
                |> Part.at (Pose.move (Tuple.first moonJewel.at) (Tuple.second moonJewel.at) 0)
           , Part.new
                { id = "main-plate"
                , name = "Main plate"
                , finish = Nickel
                , evidence = Part.evidence Part.Official "M63" "37 mm overall and 10.7 mm high; plate thickness, outline and seats are ours"
                }
                plate
           ]


pose : State -> List ( String, Pose )
pose _ =
    []


fits : List Fit
fits =
    []


studies : List Study
studies =
    []
