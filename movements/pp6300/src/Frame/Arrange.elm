module Frame.Arrange exposing (arrange)

{-| How the assembled list is laid out for taking apart: the layer each part
rides on in the exploded view, the screws, jewels and studs that come off with
their bridge or lever, the order of removal, and the engravings.
-}

import Dict
import Frame.Engraving as Engraving
import Part exposing (Part)
import Set


type alias Entry =
    { part : Part, group : String }


arrange : List Entry -> List Entry
arrange entries =
    let
        ids =
            Set.fromList (List.map (.part >> .id) entries)

        host id =
            let
                h =
                    hostName id
            in
            if Set.member h ids then
                h

            else
                id

        places =
            Dict.fromList (List.indexedMap (\i e -> ( e.part.id, ( rank e, i ) )) entries)

        members =
            List.foldl (\e -> Dict.update (host e.part.id) (Maybe.withDefault 0 >> (+) 1 >> Just)) Dict.empty entries

        key e =
            let
                h =
                    host e.part.id

                ( r, i ) =
                    Dict.get h places |> Maybe.withDefault ( 0, 0 )
            in
            ( r, i, within h e.part.id )

        dressed e =
            let
                h =
                    host e.part.id

                part =
                    e.part

                grouped =
                    if part.step == "" && Maybe.withDefault 0 (Dict.get h members) > 1 then
                        { part | step = h }

                    else
                        part
            in
            { e | part = List.foldl Part.printed (layer e.group grouped) (Engraving.on part.id) }
    in
    List.sortBy key entries |> List.map dressed


{-| Screws come off first, then what they hold, then what is set in it.
-}
within : String -> String -> Int
within h id =
    if String.contains "screw" id then
        0

    else if id == h then
        1

    else
        2


{-| Which part a screw, jewel, pillar or stud belongs to, by its name.
-}
hostName : String -> String
hostName id =
    let
        words =
            String.split "-" id

        numbered list =
            case List.reverse list of
                last :: rest ->
                    if String.toInt last /= Nothing then
                        List.reverse rest

                    else
                        list

                [] ->
                    list

        trimmed =
            numbered words

        dropLast list =
            List.take (List.length list - 1) list

        last_ =
            List.head (List.reverse trimmed) |> Maybe.withDefault ""

        stem =
            if List.head trimmed == Just "screw" || List.head trimmed == Just "jewel" then
                List.drop 1 trimmed

            else if List.member last_ [ "screw", "jewel", "pillar", "stud", "post" ] then
                dropLast trimmed

            else
                words
    in
    case String.join "-" stem of
        "centre-bridge" ->
            "train-bridge"

        "third-bridge" ->
            "train-bridge"

        "fourth-bridge" ->
            "train-bridge"

        name ->
            name


{-| Removal from the outside in: glasses, hands, dials, case, the calendar
side, the dial-side works, then bridges and wheels, and the main plate last.
-}
rank : Entry -> Int
rank { part, group } =
    let
        is prefix =
            String.startsWith prefix part.id
    in
    if is "crystal-" || is "bezel-" || is "knurl-" then
        0

    else if part.step == "hands" || part.step == "calendar-hands" then
        1

    else if is "dial-screw-" then
        2

    else if group == "Time dial" || group == "Calendar dial" || is "dial-foot-" then
        3

    else if group == "Case" || is "holder-screw-" || part.id == "movement-holder" then
        4

    else if is "calendar-plate-screw-" then
        6

    else if part.id == "calendar-plate" then
        7

    else if group == "Year" || group == "Calendar" || group == "Date repeater" then
        5

    else if is "pillar-screw-" then
        9

    else if is "plate-pillar-" || part.id == "jewel-moon" then
        11

    else if part.id == "main-plate" then
        12

    else if group == "Strike" || group == "Alarm" || group == "Keyless" then
        8

    else
        10


{-| The exploded view shows one level for each real layer; the case's middle,
its controls and the lugs stay with the main plate.
-}
layer : String -> Part -> Part
layer group part =
    if group == "Case" && not (List.any (\p -> String.startsWith p part.id) [ "crystal-", "bezel-", "knurl-" ]) then
        Part.level 2 part

    else
        part
