module Going.Follow exposing (clearance, settle)

{-| A round nose resting on a flat outline: the pose of a jumper, click or pawl
is solved from the shape it rides, not written down.
-}

import Kit exposing (Point)


segment : Point -> Point -> Point -> Float
segment ( px, py ) ( ax, ay ) ( bx, by ) =
    let
        ( dx, dy ) =
            ( bx - ax, by - ay )

        long =
            dx * dx + dy * dy

        t =
            if long == 0 then
                0

            else
                clamp 0 1 (((px - ax) * dx + (py - ay) * dy) / long)
    in
    sqrt ((px - ax - t * dx) ^ 2 + (py - ay - t * dy) ^ 2)


inside : Point -> List Point -> Bool
inside ( px, py ) outline =
    let
        crosses ( ax, ay ) ( bx, by ) =
            (ay > py) /= (by > py) && px < ax + (py - ay) / (by - ay) * (bx - ax)
    in
    List.map2 crosses outline (List.drop 1 outline ++ List.take 1 outline)
        |> List.filter identity
        |> List.length
        |> modBy 2
        |> (==) 1


{-| How far a disc's rim is from the outline; negative when it has entered.
-}
clearance : List Point -> Point -> Float -> Float
clearance outline centre radius =
    let
        near =
            List.map2 (segment centre) outline (List.drop 1 outline ++ List.take 1 outline)
                |> List.minimum
                |> Maybe.withDefault 0
    in
    if inside centre outline then
        -near - radius

    else
        near - radius


{-| The value between `free` (the nose clear of the outline) and `deep` (inside
it) at which `at` just touches. A spring presses the nose from `free` towards
`deep`.
-}
settle : { free : Float, deep : Float } -> (Float -> Float) -> Float
settle range gapAt =
    let
        -- March towards the outline first, so that a point beyond it is not skipped.
        march i =
            let
                v =
                    range.free + (range.deep - range.free) * toFloat i / 24
            in
            if i > 24 then
                range.deep

            else if gapAt v < 0 then
                halve 24 (range.free + (range.deep - range.free) * toFloat (i - 1) / 24) v

            else
                march (i + 1)

        halve n clear hit =
            let
                mid =
                    (clear + hit) / 2
            in
            if n == 0 then
                clear

            else if gapAt mid < 0 then
                halve (n - 1) clear mid

            else
                halve (n - 1) mid hit
    in
    march 1
