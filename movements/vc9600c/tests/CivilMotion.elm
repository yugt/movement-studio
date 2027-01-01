port module CivilMotion exposing (main)

{-| The civil module's solids and its poses over a day and over correction strokes, for civil-motion.test.mjs.
-}

import Astro.Civil as Civil
import Cad.Solid
import Json.Encode as E
import Model exposing (State)


port output : E.Value -> Cmd msg


state : Float -> Float -> State
state hours zone =
    let
        rest =
            Model.rest
    in
    { rest | civil = rest.civil + hours / 24, zone = zone }


{-| Times spread over a day, on no multiple of a tooth.
-}
day : List State
day =
    List.map (\i -> state (toFloat i * 0.2531) Model.rest.zone) (List.range 0 95)


{-| One hour of correction in twenty parts, at times that leave the wheels in different places.
-}
strokes : List State
strokes =
    List.concatMap
        (\( hours, zone ) -> List.map (\i -> state hours (zone + toFloat i / 20)) (List.range 0 20))
        [ ( 0, -1 ), ( 5.37, 0 ), ( 13.81, -7 ) ]


part : { a | id : String, solid : Cad.Solid.Solid } -> E.Value
part p =
    E.object [ ( "id", E.string p.id ), ( "solid", Cad.Solid.encodeSolid p.solid ) ]


poses : State -> E.Value
poses s =
    E.object (List.map (\( id, p ) -> ( id, E.list E.float [ p.angle, p.x, p.y ] )) (Civil.pose s))


data : E.Value
data =
    E.object
        [ ( "parts", E.list part Civil.parts )
        , ( "day", E.list poses day )
        , ( "strokes", E.list poses strokes )
        ]


main : Program () () Never
main =
    Platform.worker
        { init = \_ -> ( (), output data )
        , update = \msg _ -> never msg
        , subscriptions = \_ -> Sub.none
        }
