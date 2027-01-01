module Exterior.Case.Controls exposing (Serves(..), Slide, correctors, parts, passages, pockets, pose, selectorPocket, slides)

{-| Crown, pushers, the two selectors, the repeater slide and the eight correctors.

The maker names "8 correctors, 2 push buttons, 2 selectors and a slider". The flank piece at 228 degrees
carries the letters H and M in the pictures, so it is read as the hours / minutes (full strike) selector, and
the pointed lever at 139 degrees as the repeater slide.

-}

import Cad.Solid exposing (Solid(..))
import Exterior.Case.Links as Links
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
    { id = "case_repeater_slide", from = 129.3, to = 140.7, pocketFrom = 118.8, pocketTo = 141.3, travel = Links.repeaterTravel }


{-| The L / O selector on the case back. State has nothing to drive it.
-}
loSelector : Slide
loSelector =
    { id = "case_selector_lo", from = 194, to = 214, pocketFrom = 192.5, pocketTo = 215.5, travel = 0 }


slides : List Slide
slides =
    [ hoursSelector, repeaterSlide, loSelector ]


type Serves
    = Nothing_
    | Sidereal
    | Zone


{-| (angle, height) of the correctors. Five are seen in the three-quarter views, three are placed by guess,
heights estimated. Two reach a lever of the model; nothing in the model takes a correction from the others.
-}
correctors : List { angle : Float, z : Float, evidence : Evidence, serves : Serves }
correctors =
    [ { angle = 49, z = 7.6, evidence = Photo, serves = Nothing_ }
    , { angle = 79, z = 8.8, evidence = Photo, serves = Zone }
    , { angle = 265, z = 6.8, evidence = Photo, serves = Nothing_ }
    , { angle = 281, z = 6.8, evidence = Photo, serves = Nothing_ }
    , { angle = 289, z = 6.6, evidence = Photo, serves = Nothing_ }
    , { angle = Links.siderealReach.angle, z = 2.45, evidence = Inferred, serves = Sidereal }
    , { angle = 165, z = 7.6, evidence = Inferred, serves = Nothing_ }
    , { angle = 318, z = 7.6, evidence = Inferred, serves = Nothing_ }
    ]


{-| The head in its recess: stem and collar radii. The sidereal head is slimmer, to pass over a back screw.
-}
radii : Serves -> ( Float, Float )
radii serves =
    if serves == Sidereal then
        ( 0.4, 0.55 )

    else
        ( 0.5, 0.75 )


head : Serves -> List ( Float, Float )
head serves =
    let
        ( stem, collar ) =
            radii serves
    in
    [ ( stem, 21.3 ), ( stem, 21.9 ), ( collar, 21.9 ), ( collar, 22.15 ), ( 0.4, 22.3 ), ( 0, 22.35 ) ]


corrector : Int -> { angle : Float, z : Float, evidence : Evidence, serves : Serves } -> Part
corrector i c =
    let
        pin radius from =
            radial c.angle c.z (( 0, from ) :: ( radius, from ) :: ( radius, 21.3 ) :: head c.serves)

        ( source, solid ) =
            case c.serves of
                Nothing_ ->
                    ( "case correctors in the three-quarter views; serves nothing in the model"
                    , radial c.angle c.z (( 0, 21.3 ) :: head c.serves)
                    )

                Sidereal ->
                    ( "placed for the sky chart lever; the views show no corrector this low", pin 0.35 Links.siderealReach.radius )

                Zone ->
                    ( "a corrector is seen here; it works the second-zone rocker", Gear.union [ pin 0.3 18, Links.zoneFoot c.angle ] )
    in
    part ("case_corrector_" ++ String.fromInt (i + 1))
        ("Corrector " ++ String.fromInt (i + 1))
        Finish.whiteGold
        2
        c.evidence
        source
        solid


{-| The pin's bore and the recess of the head, deep enough for the head to go in.
-}
correctorPockets : { angle : Float, z : Float, evidence : Evidence, serves : Serves } -> Solid
correctorPockets c =
    let
        ( stem, collar ) =
            radii c.serves

        ( bore, floor_ ) =
            case c.serves of
                Nothing_ ->
                    ( stem, 21.3 )

                Sidereal ->
                    ( 0.35, 21.3 )

                Zone ->
                    ( 0.35, 21.3 - Links.zoneTravel 0.5 )

        -- the collar goes in with the head
        collarFloor =
            21.9 - (21.3 - floor_)

        -- one profile: Open CASCADE loses a recess fused with an overlapping bore
        inner =
            if c.serves == Nothing_ then
                [ ( 0, floor_ ) ]

            else
                [ ( 0, 17 ), ( bore, 17 ), ( bore, floor_ ) ]
    in
    radial c.angle
        c.z
        (inner
            ++ [ ( stem, floor_ ), ( stem, collarFloor ), ( collar, collarFloor ), ( collar + 0.05, 22.3 ), ( collar + 0.05, 22.6 ), ( 0, 22.6 ) ]
        )


type alias Pusher =
    { id : String, name : String, angle : Float, button : String }


pushers : List Pusher
pushers =
    [ Pusher "upper" "Upper push-piece" 300.3 "split"
    , Pusher "lower" "Lower push-piece" 255.2 "start"
    ]


pusherParts : Pusher -> List Part
pusherParts { id, name, angle, button } =
    let
        round =
            radial angle pusherZ
    in
    [ part ("case_pusher_tube_" ++ id)
        (name ++ " tube")
        Finish.whiteGold
        3
        Photo
        "diameter from aBlogtoWatch WW25-4, inside inferred"
        (round [ ( 0.65, 20 ), ( 0.95, 20 ), ( 0.95, 22.3 ), ( 1.75, 22.3 ), ( 1.75, 23.0 ), ( 1.55, 23.2 ), ( 1.0, 23.2 ), ( 1.0, 22.4 ), ( 0.65, 22.4 ) ])
    , part ("case_pusher_" ++ id)
        name
        Finish.whiteGold
        2
        Photo
        "aBlogtoWatch WW25-4, -5; stem inferred"
        (round
            [ ( 0, 18.2 ), ( 0.6, 18.2 ), ( 0.6, 20.5 ), ( 0.45, 20.5 ), ( 0.45, 20.75 ), ( 0.6, 20.75 ), ( 0.6, 23.35 ), ( 1.3, 23.35 ), ( 1.55, 23.55 ), ( 1.55, 24.2 ), ( 1.3, 24.45 ), ( 0, 24.45 ) ]
        )
    , part ("case_nose_" ++ id)
        (name ++ " stem end")
        Finish.steel
        3
        Inferred
        "bears on the operating lever of Base.Chrono"
        (Links.pusherTip angle button)
    , part ("case_push_gasket_" ++ id)
        (name ++ " gasket")
        Finish.black
        3
        Inferred
        "usual push-piece construction"
        (round [ ( 0.45, 20.5 ), ( 0.65, 20.5 ), ( 0.65, 20.75 ), ( 0.45, 20.75 ) ])
    ]
        ++ List.map
            (\( i, turn ) ->
                part ("case_push_spring_" ++ id ++ "_" ++ String.fromInt i)
                    (name ++ " spring")
                    Finish.steel
                    3
                    Inferred
                    "return spring; usual push-piece construction"
                    turn
            )
            (Links.pusherSprings angle pusherZ)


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
    [ part "case_crown" "Crown" Finish.whiteGold 2 Photo "aBlogtoWatch WW25-4, -7: diameter 6.7, Maltese cross" crown
    , part "case_stem"
        "Winding stem, outer part"
        Finish.steel
        3
        Inferred
        "joins the crown to the keyless work"
        (radial 90 Layout.stemZ [ ( 0, 18.15 ), ( 0.6, 18.15 ), ( 0.6, 24.3 ), ( 0, 24.3 ) ])
    , part "case_crown_tube"
        "Crown tube"
        Finish.whiteGold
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
        Finish.whiteGold
        2
        Photo
        "letters in aBlogtoWatch WW25-5; its role is inferred"
        (Cut (Fuse ([ body, knob ] ++ Links.selectorPeg)) [ letter (from + 3) letterH, letter (to - 3) letterM ])


repeaterSlidePart : Part
repeaterSlidePart =
    part repeaterSlide.id
        "Repeater slide"
        Finish.whiteGold
        2
        Photo
        "lever with its point beside the lower right lug, aBlogtoWatch WW25-4, -9; its role is inferred"
        (Gear.union
            (Prism
                { outline =
                    [ polar 22.4 140.7
                    , polar 23.0 140.7
                    , polar 25.0 140.4
                    , polar 25.1 139.2
                    , polar 24.4 138.5
                    , polar 23.6 137.4
                    , polar 22.9 136.0
                    , polar 22.5 134.3
                    , polar 22.4 133.0
                    , polar 22.5 131.5
                    , polar 22.5 130.2
                    , polar 22.2 129.3
                    , polar 21.5 129.3
                    , polar 21.5 132
                    , polar 21.5 135
                    , polar 21.5 138
                    , polar 21.5 140.7
                    ]
                , holes = []
                , zMin = 4.6
                , height = 2.2
                }
                :: Links.repeaterLink
            )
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
        Finish.whiteGold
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
        :: slot repeaterSlide 4.55 6.85
        :: List.map correctorPockets correctors


{-| The ways through the wall of the repeater slide's nib and of the selector's peg. A second cut of the
case middle: fused with the pockets they overlap, Open CASCADE loses the pockets.
-}
passages : List Solid
passages =
    [ sector { r0 = 18, r1 = 22.05, a = repeaterSlide.pocketFrom + 6, b = 144.1, z0 = 6.7, z1 = 7.6 }
    , sector { r0 = 17.9, r1 = 21.5, a = 225.2, b = 228.8, z0 = 5.4, z1 = 5.8 }
    ]


parts : List Part
parts =
    crownParts
        ++ List.concatMap pusherParts pushers
        ++ [ hoursSelectorPart, repeaterSlidePart, loSelectorPart ]
        ++ List.indexedMap corrector correctors


{-| The repeater slide rides on the bell crank of the strike; the selector turns with the hours-only setting.
-}
pose : State -> List ( String, Pose )
pose state =
    let
        out =
            Model.shift (0.8 * toFloat state.crown) 0

        correct i c =
            if c.serves == Zone then
                Just ( "case_corrector_" ++ String.fromInt (i + 1), Links.correctorPose state c.angle )

            else
                Nothing
    in
    [ ( "case_crown", out )
    , ( "case_stem", out )
    , ( repeaterSlide.id, Model.turn ( 0, 0 ) (degrees (Links.repeaterTurn state)) )
    , ( hoursSelector.id
      , Model.turn ( 0, 0 )
            (if state.hoursOnly then
                degrees hoursSelector.travel

             else
                0
            )
      )
    ]
        ++ List.concatMap (\p -> Links.pusherPoses state p.id p.angle p.button) pushers
        ++ List.filterMap identity (List.indexedMap correct correctors)
