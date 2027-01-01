port module Runtime exposing (camera, move, orbit, picked, render)

{-| The renderer's ports: what `shared/renderer/viewer.js` listens to and says.
-}

import Pose exposing (Pose)


port render : { mode : String, dial : Bool, spread : Int, metal : Bool, visible : List String, selected : List String, layer : String } -> Cmd msg


port camera : Float -> Cmd msg


port pose : { turn : Float, moved : List ( String, List Float ) } -> Cmd msg


port orbit : ({ x : Float, y : Float } -> msg) -> Sub msg


port picked : (Int -> msg) -> Sub msg


move : Float -> List ( String, Pose ) -> Cmd msg
move turn moved =
    pose
        { turn = turn
        , moved = List.map (\( id, p ) -> ( id, [ p.qx, p.qy, p.qz, p.qw, p.x, p.y, p.z ] )) moved
        }
