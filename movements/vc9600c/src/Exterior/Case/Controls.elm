module Exterior.Case.Controls exposing (Slide, correctors, parts, pockets, pose, selectorPocket, slides)

{-| Crown, pushers, the two selectors, the repeater slide and the eight correctors.

The maker names "8 correctors, 2 push buttons, 2 selectors and a slider". The flank piece at 228 degrees
carries the letters H and M in the pictures, so it is read as the hours / minutes (full strike) selector, and
the pointed lever at 139 degrees as the repeater slide.

-}

import Base.Chrono.Logic as Chrono
import Cad.Solid exposing (Solid(..))
import Exterior.Case.Shape as Shape exposing (part, polar, radial, radialPrism, sector)
import Finish
import Gear
import Layout
import Model exposing (Evidence(..), Part, Pose, State, Strike)


{-| Height of the pusher axes, kept below the gongs.
-}
pusherZ : Float
pusherZ =
    3


{-| A piece sliding round the case in an arc pocket: its own angles, the pocket's, and its travel,
positive towards 12 o'clock going anticlockwise.
-}
type alias Slide =
    { id : String, from : Float, to : Float, pocketFrom : Float, pocketTo : Float, travel : Float }


hoursSelector : Slide
hoursSelector =
    { id = "case_selector_hm", from = 221, to = 235, pocketFrom = 218.8, pocketTo = 235.2, travel = 2 }


repeaterSlide : Slide
repeaterSlide =
    { id = "case_repeater_slide", from = 133.3, to = 141, pocketFrom = 127.1, pocketTo = 141.3, travel = 6 }


{-| The L / O selector on the case back. State has nothing to drive it.
-}
loSelector : Slide
loSelector =
    { id = "case_selector_lo", from = 194, to = 214, pocketFrom = 192.5, pocketTo = 215.5, travel = 0 }


slides : List Slide
slides =
    [ hoursSelector, repeaterSlide, loSelector ]


{-| (angle, height) of the correctors. Five are seen in the three-quarter views, three are placed by guess.
Heights are estimates; the one at 79 degrees stands at the second-zone rocker (Astro.Civil).
-}
correctors : List ( Float, Float, Evidence )
correctors =
    [ ( 49, 7.6, Photo )
    , ( 79, 8.8, Photo )
    , ( 265, 6.8, Photo )
    , ( 281, 6.8, Photo )
    , ( 289, 6.6, Photo )
    , ( 15, 7.6, Inferred )
    , ( 165, 7.6, Inferred )
    , ( 318, 7.6, Inferred )
    ]


corrector : Int -> ( Float, Float, Evidence ) -> Part
corrector i ( a, z, evidence ) =
    part ("case_corrector_" ++ String.fromInt (i + 1))
        ("Corrector " ++ String.fromInt (i + 1))
        Finish.steel
        3
        evidence
        "flush pins in aBlogtoWatch WW25-2 and -5"
        (radial a z [ ( 0, 21.3 ), ( 0.5, 21.3 ), ( 0.5, 21.9 ), ( 0.75, 21.9 ), ( 0.75, 22.15 ), ( 0.45, 22.3 ), ( 0, 22.35 ) ])


correctorPocket : ( Float, Float, Evidence ) -> Solid
correctorPocket ( a, z, _ ) =
    radial a z [ ( 0, 21.3 ), ( 0.5, 21.3 ), ( 0.5, 21.9 ), ( 0.75, 21.9 ), ( 1.05, 22.3 ), ( 1.05, 22.6 ), ( 0, 22.6 ) ]


type alias Pusher =
    { id : String, name : String, angle : Float, button : String }


pushers : List Pusher
pushers =
    [ Pusher "upper" "Upper push-piece" 300.3 "split"
    , Pusher "lower" "Lower push-piece" 255.2 "start"
    ]


pusherParts : Pusher -> List Part
pusherParts { id, name, angle } =
    [ part ("case_pusher_tube_" ++ id)
        (name ++ " tube")
        Finish.steel
        3
        Photo
        "diameter from aBlogtoWatch WW25-4, inside inferred"
        (radial angle pusherZ [ ( 0.65, 20 ), ( 0.95, 20 ), ( 0.95, 22.3 ), ( 1.75, 22.3 ), ( 1.75, 23.0 ), ( 1.55, 23.2 ), ( 0.65, 23.2 ) ])
    , part ("case_pusher_" ++ id)
        name
        Finish.steel
        2
        Photo
        "aBlogtoWatch WW25-4, -5"
        (radial angle
            pusherZ
            [ ( 0, 18.2 ), ( 0.6, 18.2 ), ( 0.6, 23.35 ), ( 1.3, 23.35 ), ( 1.55, 23.55 ), ( 1.55, 24.2 ), ( 1.3, 24.45 ), ( 0, 24.45 ) ]
        )
    ]


{-| Fluted barrel with a Maltese cross sunk in its end, hollow over the tube.
-}
crown : Solid
crown =
    let
        flute i =
            let
                r =
                    if modBy 4 i < 2 then
                        3.36

                    else
                        3.05
            in
            polar r (toFloat i * 3)

        barrel =
            radialPrism 90 Layout.stemZ ( 23, 25.3 ) (List.map flute (List.range 0 119))

        cap =
            radial 90 Layout.stemZ [ ( 0, 25.3 ), ( 3.0, 25.3 ), ( 2.75, 25.55 ), ( 2.3, 25.63 ), ( 0, 25.63 ) ]

        arm a =
            [ polar 0.3 (a - 45), polar 1.9 (a - 22), polar 1.25 a, polar 1.9 (a + 22) ]

        cross =
            radialPrism 90 Layout.stemZ ( 25.5, 25.8 ) (List.concatMap arm [ 0, 90, 180, 270 ])
    in
    Cut (Fuse [ barrel, cap ])
        [ radial 90 Layout.stemZ [ ( 0, 22.9 ), ( 1.8, 22.9 ), ( 1.8, 24.3 ), ( 0, 24.3 ) ], cross ]


crownParts : List Part
crownParts =
    [ part "case_crown" "Crown" Finish.steel 2 Photo "aBlogtoWatch WW25-4, -7: diameter 6.7, Maltese cross" crown
    , part "case_stem"
        "Winding stem, outer part"
        Finish.steel
        3
        Inferred
        "joins the crown to the keyless work"
        (radial 90 Layout.stemZ [ ( 0, 18.15 ), ( 0.6, 18.15 ), ( 0.6, 24.3 ), ( 0, 24.3 ) ])
    , part "case_crown_tube"
        "Crown tube"
        Finish.steel
        3
        Inferred
        "usual crown construction"
        (radial 90 Layout.stemZ [ ( 0.65, 20 ), ( 0.95, 20 ), ( 0.95, 22.3 ), ( 1.7, 22.3 ), ( 1.7, 23.8 ), ( 0.65, 23.8 ) ])
    , part "case_crown_gasket"
        "Crown gasket"
        Finish.black
        3
        Inferred
        "usual crown construction"
        (radial 90 Layout.stemZ [ ( 1.7, 23.0 ), ( 1.8, 23.0 ), ( 1.8, 23.4 ), ( 1.7, 23.4 ) ])
    ]


{-| Letters H and M as outlines, one unit high.
-}
letterH : List ( Float, Float )
letterH =
    [ ( -0.4, -0.5 ), ( -0.22, -0.5 ), ( -0.22, -0.09 ), ( 0.22, -0.09 ), ( 0.22, -0.5 ), ( 0.4, -0.5 ), ( 0.4, 0.5 ), ( 0.22, 0.5 ), ( 0.22, 0.09 ), ( -0.22, 0.09 ), ( -0.22, 0.5 ), ( -0.4, 0.5 ) ]


letterM : List ( Float, Float )
letterM =
    [ ( -0.45, -0.5 ), ( -0.29, -0.5 ), ( -0.29, 0.22 ), ( 0, -0.15 ), ( 0.29, 0.22 ), ( 0.29, -0.5 ), ( 0.45, -0.5 ), ( 0.45, 0.5 ), ( 0.29, 0.5 ), ( 0, 0.12 ), ( -0.29, 0.5 ), ( -0.45, 0.5 ) ]


hoursSelectorPart : Part
hoursSelectorPart =
    let
        { from, to } =
            hoursSelector

        body =
            sector { r0 = 21.5, r1 = 22.55, a = from, b = to, z0 = 5.2, z1 = 7.2 }

        knob =
            radial ((from + to) / 2) 6.2 [ ( 0, 22.4 ), ( 0.5, 22.4 ), ( 0.5, 22.75 ), ( 0.3, 22.9 ), ( 0, 22.9 ) ]

        letter a glyph =
            radialPrism a 6.2 ( 22.4, 23 ) glyph
    in
    part hoursSelector.id
        "Strike selector (H / M)"
        Finish.steel
        2
        Photo
        "letters in aBlogtoWatch WW25-5; its role is inferred"
        (Cut (Fuse [ body, knob ]) [ letter (from + 3) letterH, letter (to - 3) letterM ])


repeaterSlidePart : Part
repeaterSlidePart =
    part repeaterSlide.id
        "Repeater slide"
        Finish.steel
        2
        Photo
        "pointed lever in aBlogtoWatch WW25-9; its role is inferred"
        (Prism
            { outline =
                [ polar 21.5 133.6
                , polar 23.2 133.6
                , polar 24.2 133.3
                , polar 24.0 134
                , polar 23.2 135.2
                , polar 22.7 136.8
                , polar 22.55 139
                , polar 22.4 141
                , polar 21.5 141
                , polar 21.5 139
                , polar 21.5 137
                , polar 21.5 135
                ]
            , holes = []
            , zMin = 4.6
            , height = 2.2
            }
        )


{-| Two lobes with a raised rib between them, flush with the back.
-}
loSelectorPart : Part
loSelectorPart =
    let
        lobe a b =
            sector { r0 = 20.4, r1 = 21.2, a = a, b = b, z0 = -1.29, z1 = -0.95 }
    in
    part loSelector.id
        "Selector (L / O)"
        Finish.steel
        1
        Photo
        "aBlogtoWatch WW25-7; its role is unknown"
        (Gear.union
            [ sector { r0 = 20.3, r1 = 21.3, a = loSelector.from, b = loSelector.to, z0 = -1.05, z1 = -0.85 }
            , lobe 194.5 202.8
            , lobe 203.5 204.5
            , lobe 205.2 213.5
            ]
        )


selectorPocket : Solid
selectorPocket =
    sector { r0 = 20.2, r1 = 21.4, a = loSelector.pocketFrom, b = loSelector.pocketTo, z0 = -1.4, z1 = -0.84 }


{-| What the controls take out of the case middle.
-}
pockets : List Solid
pockets =
    let
        bore a z =
            radial a z [ ( 0, 17 ), ( 0.95, 17 ), ( 0.95, 23 ), ( 0, 23 ) ]

        slot slide z0 z1 =
            sector { r0 = 21.4, r1 = 24.4, a = slide.pocketFrom, b = slide.pocketTo, z0 = z0, z1 = z1 }
    in
    bore 90 Layout.stemZ
        :: List.map (\p -> bore p.angle pusherZ) pushers
        ++ slot hoursSelector 5.17 7.23
        :: slot repeaterSlide 4.57 6.83
        :: List.map correctorPocket correctors


parts : List Part
parts =
    crownParts
        ++ List.concatMap pusherParts pushers
        ++ [ hoursSelectorPart, repeaterSlidePart, loSelectorPart ]
        ++ List.indexedMap corrector correctors


{-| The slide is pushed in half a second, held while the racks fall, and springs back.
-}
pushed : Maybe Strike -> Float
pushed =
    Maybe.map (\s -> clamp 0 1 (min (s.seconds / 0.5) ((1.8 - s.seconds) / 0.8))) >> Maybe.withDefault 0


slid : Slide -> Float -> ( String, Pose )
slid slide fraction =
    ( slide.id, Model.turn ( 0, 0 ) (degrees slide.travel * fraction) )


{-| A pose cannot turn about the stem, so the crown only moves out and in.
-}
pose : State -> List ( String, Pose )
pose state =
    let
        out =
            Model.shift (0.8 * toFloat state.crown) 0

        -- Inferred: 0.10 mm of the 0.15 mm between head and tube.
        depress p =
            let
                ( x, y ) =
                    polar (-0.1 * Chrono.push p.button state) p.angle
            in
            ( "case_pusher_" ++ p.id, Model.shift x y )
    in
    [ ( "case_crown", out )
    , ( "case_stem", out )
    , slid repeaterSlide (pushed state.strike)
    , slid hoursSelector
        (if state.hoursOnly then
            1

         else
            0
        )
    ]
        ++ List.map depress pushers
