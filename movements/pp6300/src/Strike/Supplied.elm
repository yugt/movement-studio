module Strike.Supplied exposing (blows)

{-| The entry for strikes whose blows other pieces count out: `AlarmStrike` and
`DateRepeat`. Their modules give the list here, in order, timed in seconds after
the release; the strike train, the hammers and the sound then follow it like any
other strike. Empty until those modules exist.
-}

import State exposing (State)
import Strike.Plan exposing (Blow)


blows : State -> List Blow
blows _ =
    []
