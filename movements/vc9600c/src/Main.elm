module Main exposing (main)

import Profile
import Studio.Viewer as Viewer


main =
    Viewer.application
        { name = Profile.name
        , summary = "Illustrative assembly · millimetres"
        , repository = Nothing
        , group = \_ _ -> Nothing
        }
