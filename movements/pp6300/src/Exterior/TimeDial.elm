module Exterior.TimeDial exposing (fits, parts, pose, studies)

{-| The time-side dial: applied figures, subdials, windows, hobnail fields,
print and hands. Places are those of `measurements/exterior.json` (EXT); the
heights are ours, none having been measured.
-}

import Cad.Solid exposing (Solid(..))
import Civil
import Display exposing (Hand(..))
import Exterior.Arbors as Arbors
import Exterior.Hands as Hands exposing (Blade(..))
import Exterior.Lettering as Lettering exposing (Tops(..))
import Exterior.Numerals as Numerals
import Exterior.Outline as Outline exposing (Point, polar)
import Exterior.Scales as Scales
import Kit exposing (span)
import Kit.Print exposing (Face(..), Mark(..), Print)
import Layout exposing (Arbor, Span)
import Part exposing (Finish(..), Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (Crown(..), State, StrikeMode(..))


blue : Finish
blue =
    Lacquer 0x1650


silver : Finish
silver =
    Lacquer 0x00D8D9D6


whiteGold : Finish
whiteGold =
    Nickel


white : Int
white =
    0x00F4F4EF


dark : Int
dark =
    0x0016181E


seen : String -> Part.Evidence
seen =
    Part.evidence Part.Photo "EXT"


surface : Span
surface =
    Layout.outside.timeDial


top : Float
top =
    surface.high


{-| What is applied to the dial stands a tenth above it.
-}
applied : Span
applied =
    span top (top + 0.1)


at : Arbor -> Point
at a =
    ( a.x, a.y )


alarmAxis : Point
alarmAxis =
    at Arbors.alarmDial


dateAxis : Point
dateAxis =
    at Arbors.timeDate


prism : Span -> List Point -> Solid
prism z outline =
    Kit.prism z { outline = outline, windows = [], holes = [] }


{-| A raised rim round an opening.
-}
frame : Span -> List Point -> List Point -> Solid
frame z outer inner =
    Kit.prism z { outline = outer, windows = [ inner ], holes = [] }


scaled : Point -> Float -> List Point -> List Point
scaled ( cx, cy ) k =
    List.map (\( x, y ) -> ( cx + k * (x - cx), cy + k * (y - cy) ))



-- Windows


isolatorWindow : Float -> List Point
isolatorWindow grow =
    let
        c =
            Layout.windows.isolator

        corner ( a, b ) =
            ( c.x + (a * (1.6 / 2 + grow) + b * (0.86 / 2 + grow)) * sqrt 0.5
            , c.y + (b * (0.86 / 2 + grow) - a * (1.6 / 2 + grow)) * sqrt 0.5
            )
    in
    List.map corner [ ( 1, 1 ), ( 1, -1 ), ( -1, -1 ), ( -1, 1 ) ]


square : Point -> Float -> List Point
square ( x, y ) side =
    let
        h =
            side / 2
    in
    [ ( x - h, y - h ), ( x + h, y - h ), ( x + h, y + h ), ( x - h, y + h ) ]


dayNightWindow : Float -> List Point
dayNightWindow =
    square ( Layout.windows.dayNight.x, Layout.windows.dayNight.y )


bellWindow : List Point
bellWindow =
    let
        c =
            Layout.windows.alarmBell
    in
    List.map (\( x, y ) -> ( c.x + x, c.y + y ))
        [ ( -0.12, 1.04 ), ( 0.16, 1.04 ), ( 0.5, 0.92 ), ( 0.7, 0.55 ), ( 0.74, -0.2 ), ( 1, -0.6 ), ( 1, -0.76 ), ( 0.3, -0.78 ), ( 0.22, -1.04 ), ( -0.22, -1.04 ), ( -0.3, -0.78 ), ( -1, -0.76 ), ( -1, -0.6 ), ( -0.74, -0.2 ), ( -0.7, 0.55 ), ( -0.5, 0.92 ) ]


{-| Two humps below an arc: the moon comes out from behind one and goes behind
the other. Held clear of the date shaft.
-}
moonAperture : List Point
moonAperture =
    let
        ( ax, ay ) =
            dateAxis

        -- A hump from its right foot to its left, less what comes within
        -- 0.75 of the shaft.
        hump cx =
            Outline.arcPoints ( ax + cx, ay - 0.03 ) 1.85 90 -90 24
                |> List.filter (\( x, y ) -> (x - ax) ^ 2 + (y - ay) ^ 2 > 0.76 ^ 2)
    in
    Outline.arcPoints ( ax, ay + 0.216 ) 3.944 -93 93 30
        ++ hump 2.08
        ++ Outline.arcPoints dateAxis 0.75 24 -24 6
        ++ hump -2.08



-- Plate


holes : List ( Point, Float )
holes =
    [ ( ( 0, 0 ), 1.2 )
    , ( alarmAxis, 0.45 )
    , ( dateAxis, 0.45 )
    , ( at Arbors.goingReserve, 0.45 )
    , ( at Arbors.strikeReserve, 0.45 )
    , ( at Arbors.strikeMode, 0.45 )
    , ( at Arbors.crownPosition, 0.45 )
    ]


dialRadius : Float
dialRadius =
    19.9


plate : Solid
plate =
    Kit.prism surface
        { outline = Outline.around ( 0, 0 ) dialRadius 120
        , windows = [ isolatorWindow 0, dayNightWindow 1.25, bellWindow, moonAperture ]
        , holes = holes
        }



-- Minute track, subdial bed and the small lettering


track : List Mark
track =
    let
        separator i =
            let
                b =
                    6 * toFloat i
            in
            line white
                (if modBy 5 i == 0 then
                    0.34

                 else
                    0.12
                )
                [ polar ( 0, 0 ) 17.7 b, polar ( 0, 0 ) 19 b ]

        ring r =
            Arc { at = ( 0, 0 ), radius = r, from = 0, to = 2 * pi, width = 0.14, ink = white }
    in
    List.map separator (List.range 0 59) ++ [ ring 17.7, ring 19 ]


{-| Circular graining of the alarm and date centres.
-}
azurage : Point -> Float -> List Mark
azurage centre outer =
    List.map (\i -> Arc { at = centre, radius = outer - 0.28 * toFloat i, from = 0, to = 2 * pi, width = 0.08, ink = 0x003C4869 })
        (List.range 0 (floor ((outer - 1) / 0.28)))


line : Int -> Float -> List Point -> Mark
line ink width points =
    Line { points = points, width = width, ink = ink }


{-| The lettering on the bare dial.
-}
dialText : List Mark
dialText =
    let
        letters pivot =
            List.concatMap
                (\( text, ( x, y ) ) ->
                    let
                        bearing =
                            atan2 (x - Tuple.first pivot) (y - Tuple.second pivot) * 180 / pi
                    in
                    Lettering.word { at = ( x, y ), up = bearing + 180, height = 0.9, width = Nothing, ink = white } text
                )

        caption text x up =
            Lettering.word { at = ( x, -16.23 ), up = up, height = 0.6, width = Nothing, ink = white } text
    in
    letters (at Arbors.strikeMode) [ ( "S", ( -10.07, -8.146 ) ), ( "G", ( -9.022, -9.301 ) ), ( "P", ( -7.971, -10.202 ) ) ]
        ++ letters (at Arbors.crownPosition) [ ( "R", ( 7.927, -10.371 ) ), ( "A", ( 9.196, -9.424 ) ), ( "H", ( 10.059, -8.188 ) ) ]
        ++ caption "SWISS" -2.32 8
        ++ caption "MADE" 1.861 -8


geneve : List Mark
geneve =
    Lettering.word { at = ( -0.005, -10.363 ), up = 0, height = 0.86, width = Just 3.5, ink = white } "GENÈVE"


aperture : List Mark
aperture =
    [ line 0x00D5D6D2 0.22 (moonAperture ++ List.take 1 moonAperture) ]


dial : Part
dial =
    Part.new
        { id = "time-dial", name = "Time dial", finish = blue, evidence = seen "windows, moon aperture, track radii and lettering; thickness and height are ours" }
        plate
        |> Part.printed { face = TimeFace, marks = azurage alarmAxis 4.8 ++ azurage dateAxis 4.5 ++ track ++ dialText ++ geneve ++ aperture ++ reserveText ++ beds }



-- Subdial rings


alarmRing : Solid
alarmRing =
    Kit.tube alarmAxis (span top (top + 0.12)) 7.25 4.85


alarmPrint : List Mark
alarmPrint =
    let
        stroke bearing from to width =
            line dark width [ polar alarmAxis from bearing, polar alarmAxis to bearing ]

        quarter i =
            let
                b =
                    3.75 * toFloat i

                box =
                    [ polar alarmAxis 4.98 (b + 0.6), polar alarmAxis 5.78 (b + 0.6), polar alarmAxis 5.78 (b + 3.15), polar alarmAxis 4.98 (b + 3.15) ]
            in
            line dark 0.07 (box ++ List.take 1 box)

        printed l =
            Lettering.arc { centre = alarmAxis, radius = 6.44, bearing = l.bearing, height = 0.82, tops = Lettering.tops l.bearing, ink = dark } l.text
    in
    List.map quarter (List.range 0 95)
        ++ List.map (\i -> stroke (15 + 30 * toFloat i) 4.9 7.05 0.14) (List.range 0 11)
        ++ List.concatMap printed Scales.alarm24


{-| The date ring, hollow beneath where the two small hands' pivots hide.
-}
dateRing : Solid
dateRing =
    Cut (Kit.tube dateAxis (span top (top + 0.14)) 7 4.54)
        (List.map (\a -> Kit.disc (at a) (span (top - 0.1) (top + 0.09)) 2.9) [ Arbors.strikeMode, Arbors.crownPosition ])


datePrint : List Mark
datePrint =
    let
        printed l =
            if l.text == "" then
                let
                    p =
                        polar dateAxis 5.77 l.bearing
                in
                [ line dark 0.34 [ Tuple.mapFirst (\x -> x - 0.17) p, Tuple.mapFirst (\x -> x + 0.17) p ] ]

            else
                Lettering.arc { centre = dateAxis, radius = 5.77, bearing = l.bearing, height = 1.32, tops = Lettering.tops l.bearing, ink = dark } l.text
    in
    List.concatMap printed Scales.date


subdials : List Part
subdials =
    [ Part.new { id = "alarm-ring", name = "Alarm dial ring", finish = silver, evidence = seen "radii, hour figures and quarter scale" } alarmRing
        |> Part.printed { face = TimeFace, marks = alarmPrint }
    , Part.new { id = "date-ring", name = "Date ring", finish = silver, evidence = seen "radii and figures; the hollows are ours" } dateRing
        |> Part.printed { face = TimeFace, marks = datePrint }
    ]



-- Applied figures


figure : Numerals.Figure -> Solid
figure f =
    Profile
        { loops = List.map (List.map List.singleton) (f.outline :: f.windows)
        , bores = []
        , zMin = applied.low
        , height = 0.18
        , bevel = 0
        }


numerals : List Part
numerals =
    List.concatMap
        (\n ->
            List.indexedMap
                (\i piece ->
                    let
                        solid =
                            if n.hour == 12 then
                                -- The alarm subdial cuts the foot of the twelve.
                                Cut (figure piece) [ Kit.disc alarmAxis (span (top - 0.1) (top + 0.4)) 7.35 ]

                            else
                                figure piece

                        ( id, name ) =
                            if List.length n.pieces > 1 then
                                ( "-" ++ String.fromInt (i + 1), ", figure " ++ String.fromInt (i + 1) )

                            else
                                ( "", "" )
                    in
                    Part.new
                        { id = "numeral-" ++ String.fromInt n.hour ++ id
                        , name = "Hour numeral " ++ String.fromInt n.hour ++ name
                        , finish = whiteGold
                        , evidence = seen "traced Breguet figure; height ours"
                        }
                        solid
                        |> Part.step "numerals"
                )
                (List.map (\p -> { outline = List.map (shift n.at) p.outline, windows = List.map (List.map (shift n.at)) p.windows }) n.pieces)
        )
        Numerals.figures


shift : Point -> Point -> Point
shift ( a, b ) ( x, y ) =
    ( a + x, b + y )



-- Bar, hobnail fields and reserve sectors


bar : Float -> Solid
bar side =
    prism applied
        (List.map (Tuple.mapFirst ((*) side))
            [ ( 1.3, -1.05 ), ( 8.8, -1.05 ), ( 8.6, 1.05 ), ( 1.3, 1.05 ) ]
        )


{-| The upper and lower left fields; the right ones mirror them.
-}
upperField : List Point
upperField =
    [ ( -12.45, 5.1 ), ( -11.5, 7.2 ), ( -10.2, 9.2 ), ( -8.9, 10.5 ), ( -7.75, 11.15 ), ( -7.85, 9 ), ( -7.75, 7 ), ( -7.35, 5.5 ), ( -6.5, 4.1 ), ( -5.4, 2.8 ), ( -3.9, 1.45 ), ( -8.8, 1.45 ), ( -9.3, 2.9 ), ( -10.2, 4 ), ( -11.2, 4.75 ) ]


lowerField : List Point
lowerField =
    [ ( -8.9, -1.45 ), ( -4.1, -1.45 ), ( -5.4, -2.9 ), ( -6.3, -4.3 ), ( -6.8, -5.3 ), ( -8.2, -6.1 ), ( -10, -7.1 ), ( -10.8, -7.15 ), ( -11.7, -6.2 ), ( -12.45, -5.15 ), ( -11.2, -4.75 ), ( -10.2, -4 ), ( -9.3, -2.9 ) ]


hobnailPitch : Float
hobnailPitch =
    0.7


fieldZ : Span
fieldZ =
    span top (top + 0.14)


{-| The grooves of a field, drawn so that the relief reads face on.
-}
grooves : List Point -> List (List Point) -> List Mark
grooves outline openings =
    let
        sides loop =
            List.map2 Tuple.pair loop (List.drop 1 loop ++ List.take 1 loop)

        edges =
            List.concatMap sides (outline :: openings)

        -- Even-odd: inside the outline and outside every opening.
        inside ( x, y ) =
            List.foldl
                (\( ( ax, ay ), ( bx, by ) ) odd ->
                    if (ay < y) /= (by < y) && x < ax + (bx - ax) * (y - ay) / (by - ay) then
                        not odd

                    else
                        odd
                )
                False
                edges

        -- The edges of the pyramids that lie wholly in the field.
        facets =
            let
                cell i j =
                    let
                        corner a b =
                            ( toFloat a * hobnailPitch, toFloat b * hobnailPitch )

                        corners =
                            [ corner i j, corner (i + 1) j, corner (i + 1) (j + 1), corner i (j + 1) ]
                    in
                    if List.all inside corners then
                        [ line 0x0058648C 0.04 [ corner i j, corner (i + 1) (j + 1) ]
                        , line 0x0058648C 0.04 [ corner (i + 1) j, corner i (j + 1) ]
                        ]

                    else
                        []
            in
            List.concatMap (\i -> List.concatMap (cell i) (List.range -18 16)) (List.range -20 19)

        -- Where the line at `c` across axis `pick` lies inside the outline.
        spans pick other c =
            let
                cuts =
                    List.filterMap
                        (\( a, b ) ->
                            if (pick a < c) == (pick b < c) then
                                Nothing

                            else
                                Just (other a + (other b - other a) * (c - pick a) / (pick b - pick a))
                        )
                        edges
                        |> List.sort

                pairs list =
                    case list of
                        u :: v :: rest ->
                            ( u, v ) :: pairs rest

                        _ ->
                            []
            in
            pairs cuts

        lines pick other point =
            let
                values =
                    List.map pick outline

                first =
                    ceiling (Maybe.withDefault 0 (List.minimum values) / hobnailPitch)

                last =
                    floor (Maybe.withDefault 0 (List.maximum values) / hobnailPitch)
            in
            List.concatMap
                (\i ->
                    let
                        c =
                            toFloat i * hobnailPitch
                    in
                    List.map (\( u, v ) -> line 0x001D2744 0.1 [ point c u, point c v ]) (spans pick other c)
                )
                (List.range first last)
    in
    facets
        ++ lines Tuple.first Tuple.second Tuple.pair
        ++ lines Tuple.second Tuple.first (\c u -> ( u, c ))


{-| A field cut by two sets of V grooves into pyramids, 0.7 apart.
-}
hobnail : List Point -> List (List Point) -> Solid
hobnail outline openings =
    let
        pitch =
            hobnailPitch

        depth =
            0.13

        xs =
            List.map Tuple.first outline

        ys =
            List.map Tuple.second outline

        low list =
            Maybe.withDefault 0 (List.minimum list)

        high list =
            Maybe.withDefault 0 (List.maximum list)

        places from to =
            List.map (\i -> toFloat i * pitch) (List.range (ceiling (from / pitch)) (floor (to / pitch)))

        -- A triangular bar along x or y, its edge down: a prism drawn as
        -- (across, up) and laid over.
        groove alongY across =
            let
                z =
                    fieldZ.high - depth

                section =
                    [ ( 0, 0 ), ( pitch / 2, depth * 1.5 ), ( -pitch / 2, depth * 1.5 ) ]

                ( from, to ) =
                    if alongY then
                        ( low ys - 0.2, high ys + 0.2 )

                    else
                        ( low xs - 0.2, high xs + 0.2 )
            in
            if alongY then
                Transform
                    { x = 0
                    , y = 0
                    , z = 0
                    , rz = pi / 2
                    , solid = AlongX z (prism (span from to) (List.map (\( a, u ) -> ( -u, a - across )) section))
                    }

            else
                AlongX z (prism (span from to) (List.map (\( a, u ) -> ( -u, a + across )) section))
    in
    Cut (prism fieldZ outline)
        (List.map (\o -> prism (span (top - 0.1) (top + 0.4)) o) openings
            ++ List.map (groove True) (places (low xs) (high xs))
            ++ List.map (groove False) (places (low ys) (high ys))
        )


mirror : List Point -> List Point
mirror =
    List.map (Tuple.mapFirst negate) >> List.reverse


fields : List Part
fields =
    let
        openings id =
            if id == "upper-right" then
                [ dayNightWindow 1.82, isolatorWindow 0.22 ]

            else
                []
    in
    List.map
        (\( id, name, outline ) ->
            Part.new { id = "hobnail-" ++ id, name = "Hobnail field, " ++ name, finish = blue, evidence = seen "outline and pitch; relief depth ours" } (hobnail outline (openings id))
                |> Part.printed { face = TimeFace, marks = grooves outline (openings id) }
                |> Part.step "hobnail"
        )
        [ ( "upper-left", "upper left", upperField )
        , ( "upper-right", "upper right", mirror upperField )
        , ( "lower-left", "lower left", lowerField )
        , ( "lower-right", "lower right", mirror lowerField )
        ]


bars : List Part
bars =
    [ Part.new { id = "bar-left", name = "Name bar, PATEK", finish = blue, evidence = seen "lettering box" } (bar -1)
        |> Part.printed { face = TimeFace, marks = Lettering.word { at = ( -5.32, -0.03 ), up = 0, height = 1.15, width = Just 4.25, ink = white } "PATEK" }
    , Part.new { id = "bar-right", name = "Name bar, PHILIPPE", finish = blue, evidence = seen "lettering box" } (bar 1)
        |> Part.printed { face = TimeFace, marks = Lettering.word { at = ( 5.18, -0.03 ), up = 0, height = 1.15, width = Just 6.01, ink = white } "PHILIPPE" }
    ]


reserve : { id : String, name : String, arbor : Arbor, from : Float, to : Float } -> Part
reserve o =
    let
        centre =
            at o.arbor

        divisions =
            List.map
                (\i ->
                    let
                        b =
                            o.from + (o.to - o.from) * toFloat i / 10
                    in
                    line 0x00566074 0.08 [ polar centre 3.27 b, polar centre 4.12 b ]
                )
                (List.range 1 9)
    in
    Part.new { id = o.id, name = o.name, finish = whiteGold, evidence = seen "sector radii, bearings, ten blocks and lettering" }
        (prism applied (Outline.annulusSector centre { inner = 3.27, outer = 4.12, from = o.from, to = o.to }))
        |> Part.printed { face = TimeFace, marks = divisions }


{-| The grooves round the reserve sectors' beds.
-}
beds : List Mark
beds =
    let
        bed arbor from =
            line 0x001D2744 0.16 (Outline.arcPoints (at arbor) 4.6 from (from + 180) 30)
    in
    [ bed Arbors.goingReserve 0, bed Arbors.strikeReserve 180 ]


reserveText : List Mark
reserveText =
    Lettering.arc { centre = at Arbors.goingReserve, radius = 2.75, bearing = 118, height = 0.74, tops = Inward, ink = white } "MOUVEMENT"
        ++ Lettering.arc { centre = at Arbors.strikeReserve, radius = 2.75, bearing = 262, height = 0.74, tops = Outward, ink = white } "SONNERIE"


reserves : List Part
reserves =
    [ reserve { id = "reserve-going", name = "Movement reserve sector", arbor = Arbors.goingReserve, from = 7.5, to = 171.5 }
    , reserve { id = "reserve-strike", name = "Strikework reserve sector", arbor = Arbors.strikeReserve, from = 188.5, to = 352.5 }
    ]


frames : List Part
frames =
    let
        rim id name solid =
            Part.new { id = id, name = name, finish = whiteGold, evidence = seen "window size; rim height ours" } solid
    in
    [ rim "frame-alarm-bell" "Bell window rim" (frame applied (scaled ( Layout.windows.alarmBell.x, Layout.windows.alarmBell.y ) 1.15 bellWindow) bellWindow)
    , rim "frame-isolator" "Isolator window rim" (frame applied (isolatorWindow 0.22) (isolatorWindow 0))
    , rim "frame-day-night" "Day and night window rim" (frame applied (dayNightWindow 1.82) (dayNightWindow 1.25))
    , rim "swiss-curve"
        "Applied curve below the date"
        (prism applied
            (Outline.arcPoints ( 0, -15.25 ) 1.3 144 216 10
                ++ Outline.arcPoints ( 0, -15.55 ) 0.8 212 148 10
            )
        )
    ]



-- Hands


central : { id : String, name : String, finish : Finish } -> Solid -> Part
central o solid =
    Part.new { id = o.id, name = o.name, finish = o.finish, evidence = seen "length and widths; thickness and height ours" } solid
        |> Part.on Layout.centre.id
        |> Part.step "hands"


small : { id : String, name : String, arbor : Arbor, z : Span, boss : Float } -> List Point -> Part
small o outline =
    Part.new { id = o.id, name = o.name, finish = whiteGold, evidence = seen "length and widths; thickness, height and pipe ours" }
        (Hands.hand { z = o.z, foot = surface.low + 0.05, boss = o.boss, pipe = 0.35, bore = 0.2 } outline)
        |> Part.at
            (Pose.turn ( 0, 0 ) -(degrees (restBearing o.id))
                |> Pose.andThen (Pose.move o.arbor.x o.arbor.y 0)
            )
        |> Part.on o.arbor.id
        |> Part.step "hands"


{-| Where a hand lies at rest. The two under the date ring rest at a setting,
since twelve o'clock would take them through the ring and a field.
-}
restBearing : String -> Float
restBearing id =
    case id of
        "mode-hand" ->
            205

        "crown-position-hand" ->
            157

        _ ->
            0


subHandHeight : Span
subHandHeight =
    span (top + 0.16) (top + 0.2)


modeHeight : Span
modeHeight =
    span (top + 0.02) (top + 0.07)


hands : List Part
hands =
    [ central { id = "zone-hand", name = "Second time zone hand", finish = Lacquer white }
        (Hands.skeleton { z = span 11.22 11.31, boss = 1.4, bore = 1.1 })
    , central { id = "hour-hand", name = "Hour hand", finish = whiteGold }
        (Hands.hand { z = span 11.33 11.45, foot = 11.33, boss = 1.2, pipe = 0, bore = 0.9 }
            (Hands.blade (Blade [ ( 0, 0.9 ), ( 3.5, 0.55 ), ( 6, 0.36 ), ( 7.3, 0.5 ), ( 7.9, 1.65 ), ( 8.6, 2.38 ), ( 9.2, 2.3 ), ( 9.9, 1.35 ), ( 10.6, 0.66 ), ( 11.5, 0.38 ), ( 12.47, 0.1 ) ]))
        )
    , central { id = "minute-hand", name = "Minute hand", finish = whiteGold }
        (Hands.hand { z = span 11.55 11.68, foot = 11.55, boss = 1.05, pipe = 0, bore = 0.7 }
            (Hands.blade (Blade [ ( 0, 0.9 ), ( 2.2, 0.56 ), ( 3.8, 0.5 ), ( 6.5, 0.66 ), ( 9.6, 0.76 ), ( 12.2, 0.62 ), ( 14.7, 0.46 ), ( 18.23, 0.1 ) ]))
        )
    , central { id = "hands-cap", name = "Central cap", finish = whiteGold }
        (Hands.cap { radius = 0.85, bore = 0.5, from = 11.7, to = 11.95 })
    , small { id = "alarm-hand", name = "Alarm hand", arbor = Arbors.alarmDial, z = subHandHeight, boss = 0.8 }
        (Hands.blade (Blade [ ( 0, 0.75 ), ( 1.9, 0.58 ), ( 3.6, 0.52 ), ( 5.97, 0.08 ) ]))
    , small { id = "date-hand", name = "Date hand, time side", arbor = Arbors.timeDate, z = subHandHeight, boss = 0.75 }
        (Hands.blade (Blade [ ( 0, 0.8 ), ( 2.2, 0.64 ), ( 3.5, 0.56 ), ( 5.2, 0.08 ) ]))
    , small { id = "going-reserve-hand", name = "Movement reserve hand", arbor = Arbors.goingReserve, z = subHandHeight, boss = 0.7 }
        (Hands.blade (Blade [ ( 0, 0.24 ), ( 3.84, 0.18 ) ]))
    , small { id = "strike-reserve-hand", name = "Strikework reserve hand", arbor = Arbors.strikeReserve, z = subHandHeight, boss = 0.7 }
        (Hands.blade (Blade [ ( 0, 0.24 ), ( 3.93, 0.18 ) ]))
    , small { id = "mode-hand", name = "Strike mode hand", arbor = Arbors.strikeMode, z = modeHeight, boss = 0.55 }
        (Hands.blade (Blade [ ( 0, 0.34 ), ( 3.59, 0.24 ) ]))
    , small { id = "crown-position-hand", name = "Crown position hand", arbor = Arbors.crownPosition, z = modeHeight, boss = 0.55 }
        (Hands.blade (Blade [ ( 0, 0.34 ), ( 3.67, 0.24 ) ]))
    ]


parts : List Part
parts =
    hands ++ numerals ++ frames ++ subdials ++ bars ++ reserves ++ fields ++ [ dial ]


{-| Each hand, where its pivot is, and what it reads.
-}
turning : List ( String, Arbor, Display.Hand )
turning =
    [ ( "zone-hand", Layout.centre, SecondZone )
    , ( "hour-hand", Layout.centre, Hour )
    , ( "minute-hand", Layout.centre, Minute )
    , ( "alarm-hand", Arbors.alarmDial, AlarmSetting24 )
    , ( "date-hand", Arbors.timeDate, DateTimeSide )
    , ( "going-reserve-hand", Arbors.goingReserve, GoingReserve )
    , ( "strike-reserve-hand", Arbors.strikeReserve, StrikeReserve )
    , ( "mode-hand", Arbors.strikeMode, StrikeModeHand )
    , ( "crown-position-hand", Arbors.crownPosition, CrownPositionHand )
    ]


pose : State -> List ( String, Pose )
pose state =
    let
        values =
            Display.fromState state
    in
    List.map
        (\( id, arbor, hand ) ->
            ( id, Pose.turn ( arbor.x, arbor.y ) (degrees (restBearing id - Display.angle hand values)) )
        )
        turning


fits : List Fit
fits =
    []


{-| The hands round their dials, and every setting of the small ones.
-}
studies : List Study
studies =
    let
        start =
            State.initial (Civil.seconds { year = 2026, month = 1, day = 1, hour = 0, minute = 0, second = 0 })

        later hours =
            { start | seconds = start.seconds + 3600 * hours }

        settings i ( mode, crown ) =
            let
                k =
                    toFloat i / 2
            in
            { start
                | mode = mode
                , crown = crown
                , reserve = { going = k, strike = k }
                , alarm = { armed = True, minutes = 480 * i }
            }
    in
    [ { name = "time dial hands"
      , states =
            List.map (\i -> later (24 * 1.37 * toFloat i + 1.07 * toFloat i)) (List.range 1 24)
                ++ List.indexedMap settings [ ( Silent, Winding ), ( Grande, AlarmSetting ), ( Petite, HandSetting ) ]
      }
    ]
