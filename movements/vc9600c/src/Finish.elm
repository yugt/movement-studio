module Finish exposing (black, blued, brushed, brushedGold, crystal, glass, gold, greenLacquer, perlage, plain, ruby, silicon, silvered, smoked, steel, white, whiteGold)

{-| The colour of a part also selects its material on the page (src/materials.js). Use these values.
-}


{-| Straight-grained rhodium or German silver: bridges.
-}
brushed : Int
brushed =
    0x00B9BDC2


{-| Circular-grained: main plates and hidden faces.
-}
perlage : Int
perlage =
    0x00A9AEB5


{-| Polished steel: pinions, arbors, levers, screws.
-}
steel : Int
steel =
    0x00D6DADF


blued : Int
blued =
    0x0027418F


{-| Polished gold: case, hands, applied markers, chatons.
-}
gold : Int
gold =
    0x00E3C27E


{-| Brushed or gilt brass: wheels.
-}
brushedGold : Int
brushedGold =
    0x00C9A45C


ruby : Int
ruby =
    0x00B0163F


{-| Sapphire crystals: almost clear.
-}
crystal : Int
crystal =
    0x00DDEBFF


{-| Tinted see-through discs (sky chart, aperture glass).
-}
glass : Int
glass =
    0x003A5BA8


black : Int
black =
    0x0014151A


{-| White lacquer or opaline.
-}
white : Int
white =
    0x00F1EEE6


{-| Opaline silvered dial.
-}
silvered : Int
silvered =
    0x00DCDBD6


silicon : Int
silicon =
    0x005A5368


plain : Int
plain =
    0x008D9096


{-| Polished 18 carat white gold: the case.
-}
whiteGold : Int
whiteGold =
    0x00E4E2DA


greenLacquer : Int
greenLacquer =
    0x002DB486


{-| Neutral grey sapphire, see-through.
-}
smoked : Int
smoked =
    0x002A2D31
