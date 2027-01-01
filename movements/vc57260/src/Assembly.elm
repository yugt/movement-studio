module Assembly exposing (group)

{-| The parts and their order come with the meshes, from tools/parts.mjs.
Here is only which neighbours in that order leave the watch in one step.
-}


{-| A pawl rides on its trip lever: pawl\_2 leaves with trip\_2.
-}
group : { a | id : String } -> { a | id : String } -> Maybe String
group first next =
    case ( String.split "_" first.id, String.split "_" next.id ) of
        ( [ "pawl", n ], [ "trip", m ] ) ->
            if n == m then
                Just "Trip lever and pawl"

            else
                Nothing

        _ ->
            Nothing
