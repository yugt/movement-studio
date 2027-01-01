port module CheckExport exposing (main)

{-| The poses of every study's states and the declared fits, for the solid
checks.
-}

import Json.Encode as E
import Modules
import Part exposing (Study)
import Pose
import State


port output : E.Value -> Cmd msg


study : Study -> E.Value
study s =
    let
        sample state =
            E.object (List.map (\( id, p ) -> ( id, Pose.encode p )) (Modules.pose state))
    in
    E.object [ ( "name", E.string s.name ), ( "samples", E.list sample s.states ) ]


main : Program () () Never
main =
    Platform.worker
        { init =
            \_ ->
                ( ()
                , output
                    (E.object
                        [ ( "studies", E.list study Modules.studies )
                        , ( "fits"
                          , E.list (\f -> E.object [ ( "a", E.string f.a ), ( "b", E.string f.b ), ( "volume", E.float f.volume ), ( "reason", E.string f.reason ) ]) Modules.fits
                          )
                        , ( "hidden", E.list E.string (Modules.hidden (State.initial 0)) )
                        ]
                    )
                )
        , update = \msg _ -> never msg
        , subscriptions = \_ -> Sub.none
        }
