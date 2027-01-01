module Exterior.TimeDial exposing (fits, parts, pose, studies)

{-| The time-side dial: print, windows and hands. So far: placeholder hour and
minute hands. `Layout.outside` says how high the dial and hands may reach.
-}

import Cad.Solid exposing (Solid)
import Kit exposing (span)
import Kit.Lever
import Layout
import Part exposing (Finish(..), Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State)


hand : { z : Float, bore : Float, boss : Float, length : Float, width : Float } -> Solid
hand o =
    Kit.Lever.lever (span o.z (o.z + 0.15))
        { path = [ ( ( 0, -2 ), o.width ), ( ( 0, 0 ), o.width ), ( ( 0, o.length ), 0.12 ) ]
        , bosses = [ ( ( 0, 0 ), o.boss ) ]
        , holes = [ ( ( 0, 0 ), o.bore ) ]
        }


placeholder : String -> String -> Solid -> Part
placeholder id name solid =
    Part.new { id = id, name = name, finish = Blued, evidence = Part.inferred "placeholder shape" } solid
        |> Part.on Layout.centre.id
        |> Part.step "hands"


parts : List Part
parts =
    [ placeholder "minute-hand" "Minute hand" (hand { z = 11.55, bore = 0.7, boss = 1.0, length = 12.5, width = 0.4 })
    , placeholder "hour-hand" "Hour hand" (hand { z = 11.3, bore = 0.9, boss = 1.3, length = 8.5, width = 0.6 })
    ]


pose : State -> List ( String, Pose )
pose state =
    [ ( "minute-hand", Pose.turn ( 0, 0 ) (Layout.turned Layout.rate.centre state) )
    , ( "hour-hand", Pose.turn ( 0, 0 ) (Layout.turned Layout.rate.hour state) )
    ]


fits : List Fit
fits =
    []


studies : List Study
studies =
    []
