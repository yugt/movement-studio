module Exterior.Case exposing (fits, parts, pose, studies)

{-| The reversing case: bezels, crystals, knurled rings, the mid-case with its
hobnail flank, crown with the repeater pusher, slide, pushers, correctors and
the two lugs. Radii, heights and the controls' places are read from the renders
(EXT, `measurements/exterior.json`; z there is measured from the mid-plane,
`mid` here). What is inside the walls is ours.
-}

import Cad.Solid exposing (Solid(..))
import Calendar.Corrector
import Exterior.Lugs as Lugs
import Exterior.Outline as Outline
import Exterior.Tools exposing (alongX, alongY, box, radial, sawtooth)
import Keyless.Plan as Plan
import Keyless.Push as Push
import Keyless.Turn as Turn
import Kit exposing (span)
import Part exposing (Finish(..), Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (Crown(..), State, StrikeKind(..), StrikeMode(..))
import Strike.Mode
import Strike.Moment
import Strike.Release


seen : String -> Part.Evidence
seen =
    Part.evidence Part.Photo "EXT"


mid : Float
mid =
    5.35


{-| The flank's radius over the hobnail crests.
-}
flank : Float
flank =
    23.85


whiteGold : Finish
whiteGold =
    Nickel


{-| The crown's axis: the stem's height and place, which `Keyless` shares.
-}
crownY : Float
crownY =
    -0.3


crownZ : Float
crownZ =
    4.9



-- Crystals, bezels and knurled rings


crystalTime : Solid
crystalTime =
    Kit.revolve ( 0, 0 ) [ ( 0, 12.4 ), ( 20.2, 12.4 ), ( 20.2, 12.95 ), ( 19.65, 13.47 ), ( 0, 13.47 ) ]


{-| Domed by about 0.75 mm.
-}
crystalCalendar : Solid
crystalCalendar =
    let
        dome base r =
            ( r, base + 0.83 * (r / 19.4) ^ 2 )

        radii =
            List.map (\i -> 19.4 * toFloat i / 12) (List.range 0 12)
    in
    Kit.revolve ( 0, 0 ) (List.map (dome -3.28) radii ++ List.map (dome -2.48) (List.reverse radii))


bezelTime : Solid
bezelTime =
    Kit.revolve ( 0, 0 )
        [ ( 20.2, 11.65 ), ( 22, 11.65 ), ( 22, 11.9 ), ( 21.35, 12.1 ), ( 20.85, 12.75 ), ( 20.4, 12.95 ), ( 20.2, 12.95 ) ]


bezelCalendar : Solid
bezelCalendar =
    Kit.revolve ( 0, 0 )
        [ ( 19.4, -2.45 ), ( 20.2, -2.45 ), ( 20.45, -2.15 ), ( 21, -1.95 ), ( 21.55, -1.35 ), ( 22, -1.15 ), ( 22, -0.95 ), ( 19.4, -0.95 ) ]


knurl : Float -> Float -> Float -> Solid
knurl from to bore =
    Kit.prism (span from to)
        { outline = sawtooth 240 22.22 21.92, windows = [], holes = [ ( ( 0, 0 ), bore ) ] }



-- Places on the flank


{-| The bearing, as an angle about z from +x, of a control that stands at `y` on
the three o'clock side (`side` 1) or the nine o'clock side (-1).
-}
bearing : Float -> Float -> Float
bearing side y =
    atan2 y (side * sqrt (flank ^ 2 - y ^ 2))


turned : Float -> Solid -> Solid
turned angle solid =
    Transform { x = 0, y = 0, z = 0, rz = angle, solid = solid }


type alias Button =
    { id : String, name : String, side : Float, y : Float, z : Float, width : Float, height : Float }


buttons : List Button
buttons =
    [ Button "pusher-alarm" "Alarm pusher" 1 11.69 mid 6.33 4.31
    , Button "pusher-date" "Date repeater pusher" 1 -12.65 mid 6.33 4.31
    , Button "pusher-zone-plus" "Second time zone pusher, forward" -1 14.95 (mid + 1.05) 7.51 4.79
    , Button "pusher-zone-minus" "Second time zone pusher, back" -1 -15.14 (mid + 1.05) 7.51 4.79
    ]


{-| A button with its stem, pointing along +x.
-}
button : Button -> Solid
button b =
    Kit.union
        [ Profile
            { loops = [ List.map List.singleton (Outline.rounded ( 24.15, 0 ) 2.3 b.width 0.9) ]
            , bores = []
            , zMin = b.z - b.height / 2
            , height = b.height
            , bevel = 0.35
            }
        , radial { y = 0, z = b.z, from = 20.2, to = 23.4, radius = 0.95 }
        ]


type alias Corrector =
    { id : String, name : String, side : Float, y : Float, z : Float }


correctors : List Corrector
correctors =
    [ Corrector "corrector-day" "Day corrector" 1 6.68 (mid - 4.3)
    , Corrector "corrector-date" "Date corrector" 1 -17.06 (mid - 4.07)
    , Corrector "corrector-moon" "Moon corrector" 1 -18.34 (mid + 2.32)
    , Corrector "corrector-month" "Month corrector" -1 -2.04 (mid - 4.22)
    , Corrector "corrector-year-plus" "Year corrector, forward" -1 -11.15 (mid - 4.22)
    , Corrector "corrector-year-minus" "Year corrector, back" -1 -13.93 (mid - 4.15)
    ]


{-| A stylus-pressed pin, dimpled, flush with the flank.
-}
correctorPin : Corrector -> Solid
correctorPin c =
    turned (bearing c.side c.y)
        (Cut (radial { y = 0, z = c.z, from = 20.5, to = 23.95, radius = 0.84 })
            [ radial { y = 0, z = c.z, from = 23.65, to = 24.2, radius = 0.35 } ]
        )


{-| What is cut into the flank, each with the angle it stands at, how far round
it reaches either way, and the tool, as built with `rz` added to its angle.
-}
flankCuts : List { angle : Float, reach : Float, tool : Float -> Solid }
flankCuts =
    let
        cut side y reach tool =
            { angle = bearing side y, reach = degrees reach, tool = \rz -> turned (bearing side y + rz) tool }

        pocket b =
            let
                w =
                    b.width / 2 + 0.15

                h =
                    b.height / 2 + 0.15
            in
            [ cut b.side b.y 11 (box ( 22.7, 27 ) ( -w, w ) ( b.z - h, b.z + h ))
            , cut b.side b.y 4 (radial { y = 0, z = b.z, from = 19.7, to = 23.1, radius = 0.975 })
            ]

        well c =
            cut c.side c.y 3 (radial { y = 0, z = c.z, from = 19.75, to = 26, radius = 0.88 })

        -- The crown's tube, the slide's bed and the way for its tongue.
        fixed angle reach tool =
            { angle = angle, reach = degrees reach, tool = \rz -> turned rz tool }
    in
    List.concatMap pocket buttons
        ++ List.map well correctors
        ++ [ fixed (bearing 1 crownY) 7 (radial { y = crownY, z = crownZ, from = 18, to = 25.5, radius = 2.3 })
           , fixed pi 26 (box ( -30, -23.25 ) ( -9.4, 9.1 ) ( 3.75, 6.45 ))
           , fixed pi 10 (box ( -30, -18 ) ( -4.1, 3.5 ) ( 4.2, 6 ))
           ]


{-| The lugs' ends of the case: flats, and bores for the shafts and pins.
-}
lugSeats : List Solid
lugSeats =
    lugSeat 1 ++ lugSeat -1


lugSeat : Float -> List Solid
lugSeat s =
    let
        way y0 y1 =
            ( min (s * y0) (s * y1), max (s * y0) (s * y1) )

        bore x radius from =
            let
                ( a, b ) =
                    way from 23
            in
            alongY { x = x, z = mid, from = a, to = b, radius = radius }
    in
    [ box ( -12, 12 ) (way 22.3 30) ( -1.2, 11.9 )

    -- the shaft turns in its bore and seats on its end
    , bore 0 1.2 20.2
    , bore -7 0.62 20.9
    , bore 7 0.62 20.9
    ]


{-| The correctors with the calendar's levers they press, and the second-zone
pushers with theirs.
-}
corrected : Corrector -> List ( String, Calendar.Corrector.Corrector )
corrected c =
    List.filter (\( id, _ ) -> id == c.id) Push.correctors


zoned : Button -> List Bool
zoned b =
    List.filter (\( id, _ ) -> id == b.id) Push.zones |> List.map Tuple.second


{-| What the push rods need bored through the inside of the mid-case.
-}
rodWays : List Solid
rodWays =
    List.concatMap
        (\c ->
            List.concatMap
                (\( _, lever ) -> Push.bores { bearing = bearing c.side c.y, height = c.z } lever)
                (corrected c)
        )
        correctors
        ++ List.concatMap
            (\b ->
                List.concatMap (Push.zoneBores { bearing = bearing b.side b.y, height = b.z }) (zoned b)
            )
            buttons


midCase : Solid
midCase =
    Kit.union (bored :: List.map bush correctors)


{-| A thin bush in a corrector's well that its pin slides in.
-}
bush : Corrector -> Solid
bush c =
    turned (bearing c.side c.y)
        (Cut (radial { y = 0, z = c.z, from = 20.3, to = 22.9, radius = 0.9 })
            [ radial { y = 0, z = c.z, from = 20, to = 24, radius = 0.86 } ]
        )


bored : Solid
bored =
    Cut
        (Kit.revolve ( 0, 0 )
            [ ( 18.6, 0 )
            , ( 22, 0 )
            , ( 22.45, 0.12 )
            , ( 23.1, 0.55 )
            , ( 23.1, 9.8 )
            , ( 23.75, 9.85 )
            , ( 23.3, 10.05 )
            , ( 23.2, 10.2 )
            , ( 22.15, 10.75 )
            , ( 19.95, 10.75 )
            , ( 19.95, 10.7 )
            , ( 18.6, 10.7 )
            ]
        )
        (List.map (\c -> c.tool 0) flankCuts ++ lugSeats ++ rodWays)


{-| The Clous de Paris flank: points left between upright grooves and rings, in
sectors of eighteen degrees. `angle` is where the sector stands; those that no
control reaches are one solid.
-}
hobnail : Float -> Solid
hobnail angle =
    let
        from =
            0.55

        to =
            9.8

        rows =
            14

        pitch =
            (to - from) / rows

        comb =
            Kit.revolve ( 0, 0 )
                (( 24.4, from - 0.5 )
                    :: ( 24.4, to + 0.5 )
                    :: List.concatMap
                        (\i ->
                            let
                                z =
                                    to - toFloat i * pitch
                            in
                            [ ( 23.95, z + pitch * 0.48 ), ( 23.47, z ), ( 23.95, z - pitch * 0.48 ) ]
                        )
                        (List.range 0 rows)
                )

        teeth =
            12

        point r k =
            ( r * cos (sectorAngle * (k / teeth - 0.5)), r * sin (sectorAngle * (k / teeth - 0.5)) )

        outline =
            point 23.45 0
                :: List.concatMap (\i -> [ point flank (toFloat i + 0.5), point 23.45 (toFloat i + 1) ]) (List.range 0 (teeth - 1))
                -- chords that stay outside the mid-case's circle
                ++ List.map (\i -> point 23.103 (toFloat i)) (List.reverse (List.range 0 teeth))

        near c =
            let
                d =
                    c.angle - angle
            in
            abs (atan2 (sin d) (cos d)) < sectorAngle / 2 + c.reach

        -- The end sectors stop at the lugs' flats.
        flats =
            if abs (sin angle) > 0.75 then
                let
                    s =
                        sin angle / abs (sin angle)
                in
                List.map (turned -angle) (lugSeat s)

            else
                []
    in
    Cut (Kit.prism (span from to) { outline = outline, windows = [], holes = [] })
        (comb :: flats ++ List.map (\c -> c.tool -angle) (List.filter near flankCuts))


sectorAngle : Float
sectorAngle =
    degrees 18


{-| Four sectors either side of three and of nine o'clock.
-}
sectors : List Float
sectors =
    List.concatMap (\middle -> List.map (\i -> middle + sectorAngle * (toFloat i - 3.5)) (List.range 0 7)) [ 0, pi ]



-- Crown, repeater pusher and slide


{-| Twenty-eight teeth round a barrel, on a tube that takes the stem.
-}
crown : Solid
crown =
    let
        along from to solid =
            alongX crownZ (solid (span from to))

        teeth =
            along 24 26.74 (\z -> Kit.prism z { outline = List.map (Kit.add ( 0, crownY )) (sawtooth 28 4.15 3.75), windows = [], holes = [] })

        tube =
            radial { y = crownY, z = crownZ, from = 21, to = 24.1, radius = 2.2 }
    in
    Cut (Kit.union [ teeth, tube ])
        [ radial { y = crownY, z = crownZ, from = 20, to = 24.2, radius = 0.5 }
        , radial { y = crownY, z = crownZ, from = 24.2, to = 27.5, radius = 1.175 }
        ]


{-| The minute repeater's pusher in the crown.
-}
repeaterPusher : Solid
repeaterPusher =
    alongX crownZ
        (Kit.revolve ( 0, crownY )
            [ ( 0, 25.1 ), ( 1.15, 25.1 ), ( 1.15, 27.55 ), ( 2, 27.55 ), ( 2, 28.7 ), ( 1.5, 29.11 ), ( 0, 29.11 ) ]
        )


slide : Solid
slide =
    Kit.union
        [ Cut
            (Profile
                { loops = [ List.map List.singleton (Outline.rounded ( -23.98, -0.29 ) 1.42 13.4 0.65) ]
                , bores = []
                , zMin = mid - 0.26 - 1.2
                , height = 2.4
                , bevel = 0.3
                }
            )
            -- the ridge for a finger is a notch either side of the middle
            [ box ( -25, -24.25 ) ( -0.9, -0.29 ) ( 2, 9 ), box ( -25, -24.25 ) ( 0.35, 0.96 ) ( 2, 9 ) ]
        , box ( -23.5, -19 ) ( -1.29, 0.71 ) ( 4.35, 5.85 )
        ]


gold : { id : String, name : String, evidence : Part.Evidence } -> Solid -> Part
gold o =
    Part.new { id = o.id, name = o.name, finish = whiteGold, evidence = o.evidence }


parts : List Part
parts =
    [ Part.new { id = "crystal-time", name = "Crystal, time side", finish = Sapphire, evidence = seen "flat, radius and height; thickness ours" } crystalTime
    , Part.new { id = "crystal-calendar", name = "Crystal, calendar side", finish = Sapphire, evidence = seen "domed by about 0.75 mm; thickness ours" } crystalCalendar
    , gold { id = "bezel-time", name = "Bezel, time side", evidence = seen "profile" } bezelTime
    , gold { id = "bezel-calendar", name = "Bezel, calendar side", evidence = seen "profile" } bezelCalendar
    , gold { id = "knurl-time", name = "Knurled ring, time side", evidence = seen "radius and height; tooth count ours" } (knurl 10.75 11.65 20.25)
    , gold { id = "knurl-calendar", name = "Knurled ring, calendar side", evidence = seen "radius and height; tooth count ours" } (knurl -0.95 0 19.75)
    ]
        ++ List.map
            (\c ->
                gold { id = c.id, name = c.name, evidence = seen "place and size; inside and push rod ours" }
                    (Kit.union
                        (correctorPin c
                            :: List.map (\( _, lever ) -> Push.rodSolid { bearing = bearing c.side c.y, height = c.z, from = 20.5 } lever) (corrected c)
                        )
                    )
                    |> Part.step "correctors"
            )
            correctors
        ++ List.map
            (\b ->
                gold { id = b.id, name = b.name, evidence = seen "place and size; engraving left out, inside ours" }
                    (Kit.union
                        (turned (bearing b.side b.y) (button b)
                            :: List.map (Push.zoneRod { bearing = bearing b.side b.y, height = b.z, from = 20.2 }) (zoned b)
                        )
                    )
                    |> Part.step "pushers"
            )
            buttons
        ++ [ gold { id = "slide", name = "Strike mode slide", evidence = seen "slot and knob; tongue ours" } slide
           , gold { id = "repeater-pusher", name = "Minute repeater pusher", evidence = seen "on the crown axis; inside ours" } repeaterPusher
           , gold { id = "crown", name = "Crown", evidence = seen "diameter and length; tooth count and bore ours" } crown
           ]
        ++ Lugs.parts
        ++ List.indexedMap
            (\i angle ->
                gold
                    { id = "hobnail-" ++ String.fromInt (i + 1)
                    , name = "Hobnail flank, sector " ++ String.fromInt (i + 1)
                    , evidence = seen "radius and pattern; pitch and sectors ours"
                    }
                    (hobnail angle)
                    |> Part.at (Pose.turn ( 0, 0 ) angle)
                    |> Part.step "flank"
            )
            sectors
        ++ [ gold { id = "mid-case", name = "Mid-case", evidence = seen "outer profile; walls and bores ours" } midCase
           ]


{-| The correctors and second-zone pushers, in as far as their levers let them.
-}
pushed : State -> List ( String, Pose )
pushed state =
    let
        inward id angle travel =
            ( id, Pose.move (-travel * cos angle) (-travel * sin angle) 0 )
    in
    List.concatMap
        (\c ->
            List.map
                (\( _, lever ) -> inward c.id (bearing c.side c.y) (Push.correctorTravel (bearing c.side c.y) lever state))
                (corrected c)
        )
        correctors
        ++ List.concatMap
            (\b ->
                List.map (\ahead -> inward b.id (bearing b.side b.y) (Push.zoneTravel (bearing b.side b.y) ahead state)) (zoned b)
            )
            buttons


pose : State -> List ( String, Pose )
pose state =
    let
        out =
            Plan.pull state.crown

        push =
            -(Turn.press (Strike.Release.press (Strike.Moment.at state)))
    in
    ( "crown", Pose.turnAbout ( 0, crownY, crownZ ) ( 1, 0, 0 ) (Plan.stemAngle state) |> Pose.andThen (Pose.move out 0 0) )
        :: ( "repeater-pusher", Pose.move (out + push) 0 0 )
        :: pushed state
        ++ ( "slide", Pose.move 0 (Strike.Mode.slideTravel (Strike.Moment.slide state)) 0 )
        :: Lugs.pose state


fits : List Fit
fits =
    []


studies : List Study
studies =
    let
        start =
            State.initial 0

        controls =
            List.concatMap
                (\( mode, position ) ->
                    let
                        at =
                            { start | mode = mode, crown = position }
                    in
                    [ at, { at | striking = Just { kind = Repeater, elapsed = 0.1 } } ]
                )
                [ ( Grande, Winding ), ( Petite, AlarmSetting ), ( Silent, HandSetting ) ]

        -- The latch in eight steps, the half turn in twenty-four.
        turns =
            List.map (\i -> 0.15 * toFloat i / 8) (List.range 1 8)
                ++ List.map (\i -> 0.15 + 0.7 * toFloat i / 24) (List.range 1 23)
                ++ List.map (\i -> 0.85 + 0.15 * toFloat i / 8) (List.range 0 8)
    in
    [ { name = "controls", states = controls }
    , { name = "reversal", states = List.map (\t -> { start | turn = t }) turns }
    ]
