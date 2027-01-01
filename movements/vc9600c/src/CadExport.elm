port module CadExport exposing (main)

import Assembly
import Exterior.Discs
import Exterior.Front
import Fits
import Json.Encode as E
import Layout
import Model exposing (Evidence(..))
import Watch.Assembly


port output : E.Value -> Cmd msg


evidence : Evidence -> String
evidence e =
    case e of
        Official ->
            "official"

        Photo ->
            "photo"

        Patent ->
            "patent"

        Inferred ->
            "inferred"


part : Assembly.Entry -> E.Value
part entry =
    Watch.Assembly.encode
        [ ( "module", E.string entry.module_ )
        , ( "group", E.string entry.part.group )
        , ( "level", E.int entry.part.level )
        , ( "color", E.int entry.part.color )
        , ( "evidence", E.string (evidence entry.part.evidence) )
        , ( "source", E.string entry.part.source )
        ]
        entry.part


{-| Add new numbers of Layout.elm here when a print needs them.
-}
layout : E.Value
layout =
    let
        axis ( x, y ) =
            E.list E.float [ x, y ]
    in
    E.object
        [ ( "caseRadius", E.float Layout.caseRadius )
        , ( "caseHeight", E.float Layout.caseHeight )
        , ( "movementRadius", E.float Layout.movementRadius )
        , ( "movementHeight", E.float Layout.movementHeight )
        , ( "moduleBack", E.float Layout.moduleBack )
        , ( "calendarAxis", axis Layout.calendarAxis )
        , ( "zoneAxis", axis Layout.zoneAxis )
        , ( "sunAxis", axis Layout.sunAxis )
        , ( "moonAxis", axis Layout.moonAxis )
        , ( "front", Exterior.Front.layout )
        , ( "windows", Exterior.Discs.encode )
        ]


data : E.Value
data =
    E.object
        [ ( "parts", E.list part Assembly.entries )
        , ( "layout", layout )
        , ( "wheels"
          , E.list
                (\w -> E.object [ ( "id", E.string w.id ), ( "arbor", E.string w.arbor ), ( "x", E.float w.x ), ( "y", E.float w.y ), ( "teeth", E.int w.teeth ), ( "module", E.float w.module_ ), ( "z", E.float w.z ), ( "height", E.float w.height ) ])
                Assembly.wheels
          )
        , ( "meshes", E.list (\( a, b ) -> E.list E.string [ a, b ]) Assembly.meshes )
        , ( "pivots"
          , E.list
                (\p -> E.object [ ( "id", E.string p.id ), ( "x", E.float p.x ), ( "y", E.float p.y ), ( "z", E.float p.z ), ( "side", E.int p.side ), ( "radius", E.float p.radius ), ( "jewel", E.bool p.jewel ) ])
                Assembly.pivots
          )
        , ( "fits", E.list (\f -> E.object [ ( "a", E.string f.a ), ( "b", E.string f.b ), ( "volume", E.float f.volume ), ( "reason", E.string f.reason ) ]) Fits.fits )
        ]


main : Program () () Never
main =
    Platform.worker
        { init = \_ -> ( (), output data )
        , update = \msg _ -> never msg
        , subscriptions = \_ -> Sub.none
        }
