port module CadExport exposing (main)

import Assembly
import Json.Encode as E
import Watch.Assembly


port output : E.Value -> Cmd msg


encode part =
    Watch.Assembly.encode
        [ ( "level", E.int part.level )
        , ( "color", E.int part.color )
        ]
        part


main : Program () () Never
main =
    Platform.worker
        { init = \_ -> ( (), output (E.list encode Assembly.parts) )
        , update = \msg _ -> never msg
        , subscriptions = \_ -> Sub.none
        }
