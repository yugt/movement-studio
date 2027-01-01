module Exterior.TimeDial exposing (fits, parts, pose, studies)

{-| The time-side dial: print, windows and hands. So far: the minute track on a
bare ring, and placeholder hour and minute hands. `Layout.outside` says how high
the dial and hands may reach.
-}

import Cad.Solid exposing (Solid)
import Kit exposing (span)
import Kit.Lever
import Kit.Print as Print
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


{-| The minute track runs from r 17.7 to 19.0 (docs/EXTERIOR.md).
-}
track : Part
track =
    let
        ink =
            0x00F2F2EE
    in
    Part.new
        { id = "minute-track"
        , name = "Minute track"
        , finish = Lacquer 0x001F3A68
        , evidence = Part.evidence Part.Photo "EXT" "track radii; the ring that carries it is ours"
        }
        (Kit.tube ( 0, 0 ) Layout.outside.timeDial 19.3 17.4)
        |> Part.printed
            { face = Print.TimeFace
            , marks =
                Print.ticks { at = ( 0, 0 ), inner = 17.7, outer = 19, count = 60, width = 0.3, ink = ink }
                    ++ Print.numerals { at = ( 0, 0 ), radius = 17.5, size = 0.3, ink = ink }
                        (List.map (\n -> String.fromInt (5 * n)) (List.range 1 11 |> (::) 12))
            }


parts : List Part
parts =
    [ track
    , placeholder "minute-hand" "Minute hand" (hand { z = 11.55, bore = 0.7, boss = 1.0, length = 17.5, width = 0.4 })
    , placeholder "hour-hand" "Hour hand" (hand { z = 11.3, bore = 0.9, boss = 1.3, length = 12.5, width = 0.6 })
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
