port module KitExport exposing (main)

{-| One of each Kit shape, built by tests/kit.mjs to prove it a sound solid.
-}

import Cad.Solid exposing (Solid, encodeSolid)
import Json.Encode as E
import Kit exposing (span)
import Kit.Lever as Lever
import Kit.Wheel as Wheel
import Layout


port output : E.Value -> Cmd msg


flat : List Kit.Point -> Solid
flat outline =
    Kit.prism (span 0 0.3) { outline = outline, windows = [], holes = [ ( ( 0, 0 ), 0.2 ) ] }


samples : List ( String, Solid )
samples =
    [ ( "disc", Kit.disc ( 1, 2 ) (span 0 1) 2 )
    , ( "tube", Kit.tube ( 0, 0 ) (span 0 1) 2 1 )
    , ( "prism", Kit.prism (span 0 0.5) { outline = Kit.circle ( 0, 0 ) 3 24, windows = [ Kit.circle ( 1, 0 ) 0.5 8 ], holes = [ ( ( -1, 0 ), 0.4 ) ] } )
    , ( "plate", Kit.plate (span 0 0.8) ( 0, 0 ) 5 [ ( ( 1, 1 ), 0.5 ), ( ( 1.5, 1 ), 0.5 ) ] )
    , ( "union", Kit.union [ Kit.disc ( 0, 0 ) (span 0 1) 1, Kit.disc ( 1, 0 ) (span 0 1) 1 ] )
    , ( "arbor", Kit.arbor ( 0, 0 ) [ { radius = 0.1, from = 0, to = 0.3 }, { radius = 0.4, from = 0.3, to = 2 }, { radius = 0.1, from = 2, to = 2.3 } ] )
    , ( "jewel", Kit.jewel { radius = 0.7, hole = 0.15, z = span 0 0.4 } )
    , ( "screw", Kit.screw { head = 0.8, headHeight = 0.4, shank = 0.35, length = 0.9 } )
    , ( "wheel", Wheel.wheel { bore = 0.3 } Layout.minuteWheel )
    , ( "pinion", Wheel.wheel { bore = 0 } Layout.escapePinion )
    , ( "spoked", Wheel.spoked { bore = 0.3, spokes = 5, hub = 0.7, arm = 0.35, rim = 0.4 } Layout.centreWheel )
    , ( "ratchet", flat (Wheel.ratchet ( 0, 0 ) { teeth = 24, tip = 3, root = 2.6, turn = 0 }) )
    , ( "star", flat (Wheel.star ( 0, 0 ) { points = 7, tip = 2, root = 1.2, turn = 0 }) )
    , ( "snail", flat (Wheel.snail ( 0, 0 ) { radii = List.map (\i -> 3 - 0.15 * toFloat i) (List.range 0 11), turn = 0 }) )
    , ( "rack", flat (Wheel.rack ( 0, 0 ) { radius = 5, mod = 0.25, teeth = 12, from = 0, hub = 0.6 }) )
    , ( "lever", Lever.lever (span 0 0.3) { path = [ ( ( 0, 0 ), 0.5 ), ( ( 4, 0 ), 0.3 ), ( ( 6, 2 ), 0.2 ) ], bosses = [ ( ( 0, 0 ), 0.9 ) ], holes = [ ( ( 0, 0 ), 0.3 ) ] } )
    , ( "wire", Lever.wire { z = 0, radius = 0.15 } [ ( 0, 0 ), ( 3, 0.5 ), ( 5, 2 ), ( 5, 5 ) ] )
    ]


main : Program () () Never
main =
    Platform.worker
        { init = \_ -> ( (), output (E.object (List.map (\( name, solid ) -> ( name, encodeSolid solid )) samples)) )
        , update = \msg _ -> never msg
        , subscriptions = \_ -> Sub.none
        }
