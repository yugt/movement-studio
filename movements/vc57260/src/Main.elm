module Main exposing (main)

import Assembly
import Studio.Viewer as Viewer


main =
    Viewer.application
        { name = "江诗丹顿 57260"
        , summary = "静态分解 · 顺序为推测"
        , repository = Nothing
        , group = Assembly.group
        }
