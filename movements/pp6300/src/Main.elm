module Main exposing (main)

import Presentation
import Runtime
import Session exposing (Flags, Model, Msg(..), running)
import Studio.Exploded as Exploded
import Studio.Navigation as Navigation
import Studio.Shell as Shell


main : Program Flags Model Msg
main =
    Shell.application
        { capabilities = Navigation.capabilities Navigation.Dial [ Navigation.Back, Navigation.Exploded Exploded.Stack ]
        , slug = .tab
        , init = Session.init
        , update = Shell.timed running Session.update
        , page = .page
        , restore = Restore
        , history = history
        , shortcut =
            \m key ->
                if key == Shell.Escape || not m.notes then
                    Just (Key key)

                else
                    Nothing
        , view = Presentation.view
        , subscriptions =
            \m ->
                Sub.batch
                    [ Runtime.picked Inspect
                    , Runtime.orbit Orbit
                    , Shell.clock (running m) Tick Refresh
                    ]
        }


history : Msg -> Shell.History
history msg =
    case msg of
        Restore _ ->
            Shell.Restore

        Orbit _ ->
            Shell.Replace

        _ ->
            Shell.Push
