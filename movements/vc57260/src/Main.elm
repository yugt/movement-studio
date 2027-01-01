module Main exposing (main)

import Assembly
import Studio.Viewer as Viewer


main =
    Viewer.application
        { name = "57260 pocket watch"
        , summary = "Static parts view · order of removal is an estimate"
        , repository = Nothing
        , group = Assembly.group
        }
