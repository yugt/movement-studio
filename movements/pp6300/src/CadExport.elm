port module CadExport exposing (main)

import Cad.Solid exposing (encodeSolid)
import Json.Encode as E
import Layout
import Modules
import Part


port output : E.Value -> Cmd msg


encode : Modules.Entry -> E.Value
encode { part, group } =
    E.object
        (Part.encode { part | group = group }
            ++ [ ( "solid", encodeSolid part.solid ) ]
        )


main : Program () () Never
main =
    Platform.worker
        { init =
            \_ ->
                ( ()
                , output
                    (E.object
                        [ ( "parts", E.list encode Modules.parts )
                        , ( "levels", E.list E.float Layout.levelEdges )
                        ]
                    )
                )
        , update = \msg _ -> never msg
        , subscriptions = \_ -> Sub.none
        }
