module Frame.Engraving exposing (on)

{-| The gilt engraving on the movement's large bridge, as the pictured
calibre-300 bridges carry it. The wording is from the picture; letter form,
size and place on our bridge are ours.
-}

import Kit.Print exposing (Mark(..), Print)


gilt : Int
gilt =
    0x00946A14


line : Float -> Float -> Float -> String -> Mark
line u v size text =
    Text { at = ( u, v ), size = size, turn = 0, ink = gilt, text = text }


{-| Laid out as seen from the calendar side.
-}
barrelBridge : Print
barrelBridge =
    Kit.Print.mirrored
        [ line -7.8 -3.6 1.25 "PATEK PHILIPPE"
        , line -7.8 -5.4 0.7 "GENÈVE  SWISS"
        , line -7.6 -10.1 0.4 "ONE HUNDRED AND EIGHT (108) JEWELS"
        , line -7.4 -11.1 0.4 "ADJUSTED TO HEAT COLD ISOCHRONISM"
        , line -6.9 -12.1 0.4 "AND SIX (6) POSITIONS"
        , line -6.6 -13.5 0.5 "36-750"
        ]


on : String -> List Print
on id =
    if id == "barrel-bridge" then
        [ barrelBridge ]

    else
        []
