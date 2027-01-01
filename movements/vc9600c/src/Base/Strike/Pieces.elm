module Base.Strike.Pieces exposing (items, pivotList, toothed)

{-| The pieces on the one shaft (CH719884A2): hour piece, quarter piece with four tooth planes, minute
piece, hook, flange and latch; the isolation lever and the H/M selector (CH720109B1, CH720110B1).
-}

import Base.Strike.Geometry exposing (..)
import Base.Strike.Hammers as Hammers
import Base.Strike.Kinematics as Kinematics exposing (Tooth)
import Base.Strike.Racks as Racks
import Cad.Solid exposing (Solid(..))
import Finish
import Gear
import Model exposing (Evidence(..), Pivot, Pose, State)


{-| A disc of the root radius with the given teeth, their pallet standing at `tip` degrees.
-}
toothed : Int -> List Tooth -> List Point
toothed hammer teeth =
    let
        tip =
            hammerTip hammer

        cliff =
            Hammers.cliff hammer

        root =
            Kinematics.rootRadius

        wrap a =
            a - 360 * toFloat (floor (a / 360))

        spans =
            List.map (\t -> ( wrap (tip + t.release), t.width )) teeth

        clear a =
            List.all (\( from, w ) -> wrap (a - from + 0.5) > w + 1) spans

        ring =
            List.range 0 59
                |> List.map (\i -> toFloat i * 6)
                |> List.filter clear
                |> List.map (\a -> ( a, polar shaft root a ))

        tooth ( from, w ) =
            [ ( from + cliff - 0.05, polar shaft root (from + cliff - 0.05) )
            , ( from + cliff, polar shaft Kinematics.tipRadius (from + cliff) )
            , ( from + w, polar shaft root (from + w) )
            ]
    in
    (ring ++ List.concatMap tooth spans)
        |> List.sortBy Tuple.first
        |> List.map Tuple.second


hammerTip : Int -> Float
hammerTip number =
    Hammers.hammers
        |> List.filter (\h -> h.number == number)
        |> List.map Hammers.tipAt
        |> List.head
        |> Maybe.withDefault 0


{-| A piece turns clockwise as it falls.
-}
turned : (Kinematics.Motion -> Float) -> State -> Pose
turned angle state =
    Model.turn shaft (degrees -(angle (Kinematics.motion state.strike)))


{-| A closed strip of an annulus.
-}
sector : Point -> Float -> Float -> Float -> Float -> List Point
sector at inner outer from to =
    arc at outer from to ++ List.reverse (arc at inner from to)



-- Hour piece


{-| Direction of pin 402 at rest.
-}
drivePin : Float
drivePin =
    60


hourPiece : Solid
hourPiece =
    let
        l =
            layer 0
    in
    Gear.union
        [ plate l.z l.top [ ( shaft, 0.36 ) ] (toothed 4 Kinematics.hourTeeth)
        , pin (polar shaft 1.5 drivePin) 0.12 l.z (layer 1).top
        ]



-- Quarter piece


{-| Lug and hook pivot.
-}
hookPivot : Point
hookPivot =
    polar shaft 1.8 170


rackPinion : Int -> Float -> Solid
rackPinion i phase =
    let
        l =
            layer i
    in
    plate l.z l.top [ ( shaft, 0.36 ) ] (Gear.toothOutline { teeth = 24, module_ = 0.1, phase = phase } shaft)


{-| Planes q4 to q1 are layers 1 to 4: the plane of hammer n is layer 5 - n.
-}
quarterPiece : Float -> Solid
quarterPiece phase =
    let
        plane number =
            let
                l =
                    layer number

                outline =
                    toothed (5 - number) (Kinematics.quarterTeeth (5 - number))

                slot =
                    -- Pin 402 has the length of this slot to run in before it meets the end.
                    sector shaft 1.34 1.66 (drivePin - 260) (drivePin + 4.8)
            in
            Gear.plate
                { outline = outline
                , holes =
                    if number == 1 then
                        [ slot ]

                    else
                        []
                , bores = [ ( shaft, 0.36 ) ]
                , z = l.z
                , height = l.top - l.z
                }
    in
    Gear.union
        (tube shaft 0.36 0.55 (layer 1).z (layer 5).top
            :: rackPinion 5 phase
            :: pin hookPivot 0.12 (layer 4).z (layer 8).top
            :: List.map plane (List.range 1 4)
        )



-- Minute piece


{-| Directions of the hook's tip and of its tail pin.
-}
hookTip : Point
hookTip =
    polar shaft 1.05 195


hookTail : Point
hookTail =
    along hookPivot hookTip (0.25 * distance hookPivot hookTip)


ratchetBases : Float -> List Point
ratchetBases tipAngle =
    let
        notch m =
            let
                a =
                    tipAngle + toFloat m * 6
            in
            [ ( a - 2.7, polar shaft 1.08 (a - 2.7) ), ( a - 2.3, polar shaft 1 (a - 2.3) ), ( a + 2.3, polar shaft 1 (a + 2.3) ), ( a + 2.5, polar shaft 1.08 (a + 2.5) ) ]

        wrap a =
            a - 360 * toFloat (floor (a / 360))

        rest =
            List.range 0 59
                |> List.map (\i -> toFloat i * 6)
                |> List.filter (\a -> wrap (a - tipAngle + 5) > 14 * 6 + 8)
                |> List.map (\a -> ( a, polar shaft 1.08 a ))
    in
    (List.concatMap notch (List.range 0 14) ++ rest)
        |> List.sortBy (Tuple.first >> wrap)
        |> List.map Tuple.second


minutePiece : Float -> Solid
minutePiece phase =
    let
        teeth =
            layer 6
    in
    Gear.union
        [ Gear.plate
            { outline = toothed 1 Kinematics.minuteTeeth
            , holes = [ sector shaft 1.6 2 (170 - 93) (170 + 93) ]
            , bores = [ ( shaft, 0.36 ) ]
            , z = teeth.z
            , height = teeth.top - teeth.z
            }
        , tube shaft 0.36 0.75 teeth.z (layer 8).top
        , rackPinion 7 phase
        , plate (layer 8).z (layer 8).top [ ( shaft, 0.36 ) ] (ratchetBases (angleOf shaft hookTip))
        ]



-- Hook and flange


hook : Solid
hook =
    let
        l =
            layer 8
    in
    Gear.union
        [ Gear.lever { path = [ ( hookPivot, 0.34 ), ( hookTail, 0.24 ), ( hookTip, 0.06 ) ], bores = [ ( hookPivot, 0.12 ) ], z = l.z, height = l.top - l.z }
        , pin hookTail 0.08 l.z (layer 9).top
        ]


{-| Turn of the hook that takes its tip 0.28 out of the bases.
-}
hookThrow : Float
hookThrow =
    swing hookPivot shaft hookTip * 0.28 / distance hookPivot hookTip


{-| A point of the hook at a lift of 0 to 1, as seen on the quarter piece at rest.
-}
lifted : Float -> Point -> Point
lifted lift =
    turnedBy (hookThrow * lift) hookPivot


{-| Radius of the ratchet bases `d` degrees round from the first.
-}
baseRadius : Float -> Float
baseRadius d =
    let
        n =
            round (d / 6)

        x =
            d - toFloat n * 6
    in
    if n < 0 || n > 14 || x < -2.7 || x > 2.5 then
        1.08

    else if x < -2.3 then
        1.08 - 0.08 * (x + 2.7) / 0.4

    else if x > 2.3 then
        1 + 0.08 * (x - 2.3) / 0.2

    else
        1


{-| The tip of the hook and the flanks behind it.
-}
hookNose : List Point
hookNose =
    List.map (\i -> add hookTip (Gear.pointAt ( 0, 0 ) 0.03 (degrees (toFloat i * 45)))) (List.range 0 7)
        ++ List.concatMap
            (\i ->
                let
                    d =
                        toFloat i * 0.012

                    at =
                        along hookTip hookTail d

                    side =
                        scale (0.03 + 0.09 * d / distance hookTip hookTail) (unit (perp (minus hookTail hookTip)))
                in
                [ add at side, minus at side ]
            )
            (List.range 1 25)


{-| Least lift (0 to 1.3) at which `clear` holds.
-}
leastLift : (Float -> Bool) -> Float
leastLift clear =
    let
        search low high n =
            if n == 0 then
                high

            else if clear ((low + high) / 2) then
                search low ((low + high) / 2) (n - 1)

            else
                search ((low + high) / 2) high (n - 1)
    in
    if clear 0 then
        0

    else
        search 0 1.3 12


{-| 0 engaged, 1 lifted: whichever lifts it more, the flange under its tail pin or a base passing under its
tip while the quarter piece turns against the minute piece.
-}
hookLift : Kinematics.Motion -> Float
hookLift m =
    let
        onFlange lift =
            List.all
                (\i ->
                    let
                        p =
                            add (lifted lift hookTail) (Gear.pointAt ( 0, 0 ) 0.08 (degrees (toFloat i * 45)))

                        a =
                            angleOf shaft p - m.quarter - angleOf shaft hookTail

                        turn =
                            a - 360 * toFloat (round (a / 360))
                    in
                    distance shaft p >= flangeRadius turn
                )
                (List.range 0 7)

        onBases lift =
            List.all
                (\p ->
                    let
                        q =
                            lifted lift p

                        a =
                            angleOf shaft q - angleOf shaft hookTip + m.minute - m.quarter
                    in
                    distance shaft q >= baseRadius (a - 360 * toFloat (floor ((a + 180) / 360))) - 0.001
                )
                hookNose
    in
    max (leastLift onFlange) (leastLift onBases)


hookPose : State -> Pose
hookPose state =
    let
        -- At rest the tip lies in the first base as modelled.
        lift =
            if state.strike == Nothing then
                0

            else
                hookLift (Kinematics.motion state.strike)
    in
    Model.compose (turned .quarter state) (Model.turn hookPivot (hookThrow * lift))


{-| Radius of the flange under a tail pin that stands `turn` degrees from where it does at rest.
-}
flangeRadius : Float -> Float
flangeRadius turn =
    let
        small =
            distance shaft hookTail - 0.085

        large =
            distance shaft (lifted 1 hookTail) - 0.085

        x =
            turn + Kinematics.flange
    in
    if x >= 0 then
        small

    else if x <= -3 then
        large

    else
        small * large * sin (degrees 3) / (small * sin (degrees -x) + large * sin (degrees (3 + x)))


{-| The fixed cam under the hook's tail pin: small radius where the piece is near home, large where it
has fallen more than the flange angle.
-}
flange : Solid
flange =
    let
        l =
            layer 9

        az =
            angleOf shaft hookTail

        small =
            flangeRadius 0

        large =
            flangeRadius -90

        low =
            az - Kinematics.flange

        outer =
            arc shaft large (az - 122) (low - 3) ++ arc shaft small low (az + 95)
    in
    -- Relieved for the winding rack, which runs in the same plane.
    Cut
        (Fuse
            [ prism l.z l.top (outer ++ arc shaft 1.34 (az + 95) (az - 122))
            , prism l.z l.top (box (polar shaft 1.4 (az - 120)) 0.3 flangeStud 0.5)
            , pin flangeStud 0.25 l.z l.top
            ]
        )
        [ pin Racks.leverAxis 8.97 (l.z - 0.1) (l.top + 0.1) ]


flangeStud : Point
flangeStud =
    polar shaft 2.6 (angleOf shaft hookTail - 120)



-- All-or-nothing


latchPivot : Point
latchPivot =
    polar shaft 3.8 150


latchNose : Point
latchNose =
    polar shaft 1.82 159


latchTail : Point
latchTail =
    along latchNose latchPivot (distance latchNose latchPivot + 0.9)


latch : Solid
latch =
    let
        l =
            layer 7
    in
    Gear.lever
        { path = [ ( latchNose, 0.1 ), ( latchPivot, 0.55 ), ( latchTail, 0.25 ) ]
        , bores = [ ( latchPivot, 0.2 ) ]
        , z = l.z
        , height = l.top - l.z
        }


{-| 1 while the latch is out of the way of the quarter piece.
-}
latchOpen : State -> Float
latchOpen state =
    case state.strike of
        Nothing ->
            0

        Just s ->
            let
                home =
                    Kinematics.duration s - 0.3
            in
            clamp 0 1 (min ((s.seconds - 0.42) / 0.08) ((home + 0.1 - s.seconds) / 0.1))


latchPose : State -> Pose
latchPose state =
    Model.turn latchPivot (swing latchPivot shaft latchNose * 0.5 / distance latchPivot latchNose * latchOpen state)


{-| Lever 46: rocked by the cam when the slide is pushed home, it rocks the latch.
-}
nothingPivot : Point
nothingPivot =
    ( -11.6, -6.9 )


allOrNothing : Solid
allOrNothing =
    let
        l =
            layer 8
    in
    Gear.lever
        { path = [ ( add latchTail ( -0.05, -0.36 ), 0.3 ), ( ( -15.2, -2.8 ), 0.3 ), ( nothingPivot, 0.6 ), ( ( -8.4, -5.5 ), 0.3 ) ]
        , bores = [ ( nothingPivot, 0.2 ) ]
        , z = l.z
        , height = l.top - l.z
        }


camPivot : Point
camPivot =
    ( -7.3, -4.4 )


cam : Solid
cam =
    let
        l =
            layer 8
    in
    Gear.lever { path = [ ( camPivot, 0.6 ), ( ( -8.2, -4.9 ), 0.25 ) ], bores = [ ( camPivot, 0.2 ) ], z = l.z, height = l.top - l.z }



-- Isolation lever and selector


{-| Direction from the shaft of the isolation lever's nose: just ahead of the first q3 tooth.
-}
noseAt : Float
noseAt =
    hammerTip 3
        + (Kinematics.quarterTeeth 3 |> List.map .release |> List.minimum |> Maybe.withDefault 0)
        - 1


noseEngaged : Point
noseEngaged =
    polar shaft 3 noseAt


isolationPivot : Point
isolationPivot =
    add noseEngaged (scale 4.5 (perp (polar ( 0, 0 ) 1 noseAt)))


{-| Turn of the lever that takes the nose 0.3 clear of the teeth.
-}
retract : Float
retract =
    swing isolationPivot shaft noseEngaged * 0.3 / 4.5


{-| The parts are modelled retracted, as in the full strike.
-}
turnedBy : Float -> Point -> Point -> Point
turnedBy a ( cx, cy ) ( x, y ) =
    ( cx + (x - cx) * cos a - (y - cy) * sin a, cy + (x - cx) * sin a + (y - cy) * cos a )


{-| The selector's radius and direction (228 degrees clockwise from 12 is 222 here).
-}
selectorRadius : Float
selectorRadius =
    17


selectorAt : Float
selectorAt =
    222


selectorPin : Point
selectorPin =
    polar ( 0, 0 ) selectorRadius selectorAt


isolationLever : Solid
isolationLever =
    let
        high =
            layer 2

        low =
            layer 1

        out =
            turnedBy retract isolationPivot

        shoulder =
            out (polar shaft 3.65 noseAt)
    in
    Cut
        (Fuse
            [ prism high.z high.top (box isolationPivot 0.6 shoulder 0.3)
            , prism high.z high.top (box (along shoulder (out noseEngaged) -0.1) 0.28 (out noseEngaged) 0.08)
            , pin isolationPivot 0.38 low.z high.top
            , prism low.z low.top (box isolationPivot 0.6 selectorPin 0.34)
            , pin selectorPin 0.16 5.78 low.top
            ]
        )
        [ pin isolationPivot 0.2 (low.z - 0.1) (high.top + 0.1) ]


isolationAngle : State -> Float
isolationAngle state =
    if state.hoursOnly then
        -retract

    else
        0


{-| The H/M slide turns the carriage by 2 degrees, as far as the slide on the case; its inclined slot
turns the lever.
-}
selectorTravel : State -> Float
selectorTravel state =
    if state.hoursOnly then
        degrees 2

    else
        0


fixedPins : List Point
fixedPins =
    [ polar ( 0, 0 ) selectorRadius (selectorAt - 10), polar ( 0, 0 ) selectorRadius (selectorAt + 10) ]


carriage : Solid
carriage =
    let
        l =
            layer 0

        slot pinAt =
            let
                a =
                    angleOf ( 0, 0 ) pinAt
            in
            sector ( 0, 0 ) (selectorRadius - 0.17) (selectorRadius + 0.17) (a - 3.3) (a + 3.3)

        -- Where the lever's pin stands in the carriage, full strike and hours only.
        full =
            selectorPin

        hours =
            turnedBy (degrees -2) ( 0, 0 ) (turnedBy -retract isolationPivot selectorPin)

        pinSlot =
            box (along full hours -0.18) 0.36 (along hours full -0.18) 0.36

        -- The case's H/M peg stands in this notch of the rim and turns the carriage.
        notch =
            box (polar ( 0, 0 ) 17.8 selectorAt) 0.41 (polar ( 0, 0 ) 18.1 selectorAt) 0.41
    in
    Cut
        (Gear.plate
            { outline = sector ( 0, 0 ) 16.4 18 (selectorAt - 14.5) (selectorAt + 14.5)
            , holes = pinSlot :: List.map slot fixedPins
            , bores = []
            , z = l.z
            , height = (layer 1).z - l.z
            }
        )
        [ prism (l.z - 0.1) (layer 1).z notch ]


{-| The flexible layer with its two snap clips: one of the fixed pins is always held.
-}
clips : Solid
clips =
    let
        l =
            layer 1

        a =
            selectorAt

        jaw from to =
            prism l.z l.top (sector ( 0, 0 ) 17.7 17.87 from to)
    in
    Gear.union
        [ prism l.z (l.z + 0.06) (sector ( 0, 0 ) 17.82 17.97 (a - 13.5) (a + 13.5))
        , jaw (a - 13.5) (a - 11.5)
        , jaw (a + 11.5) (a + 13.5)
        ]


selectorPose : State -> Pose
selectorPose state =
    Model.turn ( 0, 0 ) (selectorTravel state)



-- Assembly


items : Float -> Float -> List Item
items quarterPhase minutePhase =
    let
        part =
            item 5

        screwPin at i =
            fixed (part Finish.steel Patent "CH720110B1 (720)" ("selector_pin_" ++ String.fromInt i) ("Selector pin " ++ String.fromInt i) (pin at 0.16 5.75 6.12))
    in
    [ moving (turned .shaft)
        (part Finish.steel Patent "CH719884A2 (40, 402)" "hour_piece" "Hour piece, 12 teeth" hourPiece)
    , moving (turned .quarter)
        (part Finish.steel Patent "CH719884A2 (50); Westminster slots from PATENTS.md 6" "quarter_piece" "Quarter piece, four tooth planes" (quarterPiece quarterPhase))
    , moving (turned .minute)
        (part Finish.brushedGold Patent "CH719884A2 (100, 1006)" "minute_piece" "Minute piece, 14 teeth and 15 bases" (minutePiece minutePhase))
    , moving hookPose
        (part Finish.blued Patent "CH719884A2 (510)" "hook" "Quarter-minute hook" hook)
    , fixed (part Finish.brushed Patent "CH719885B1 (130, 150)" "flange" "Hook flange" flange)
    , moving latchPose
        (part Finish.steel Patent "CH719884A2 (462)" "latch" "All-or-nothing latch" latch)
    , moving (\s -> Model.turn nothingPivot (0.02 * latchOpen s))
        (part Finish.steel Patent "CH719884A2 (46); path inferred" "all_or_nothing" "All-or-nothing lever" allOrNothing)
    , moving (\s -> Model.turn camPivot (-0.03 * latchOpen s))
        (part Finish.steel Patent "CH719884A2 (114); shape inferred" "release_cam" "All-or-nothing cam" cam)
    , moving (\s -> Model.turn isolationPivot (isolationAngle s))
        (part Finish.blued Patent "CH720109B1 (700)" "isolation_lever" "Hours-only isolation lever" isolationLever)
    , moving selectorPose
        (part Finish.steel Patent "CH720110B1 (714); H/M slide at 228 degrees" "selector" "Selector carriage" carriage)
    , moving selectorPose
        (part Finish.steel Patent "CH720110B1 (722, 724)" "selector_clips" "Selector clip layer" clips)
    ]
        ++ List.indexedMap (\i p -> screwPin p (i + 1)) fixedPins


pivotList : List Pivot
pivotList =
    pivots "shaft" shaft 0.35 True 3.25 7.46
        ++ pivots "flange" flangeStud 0.25 False (layer 9).z (layer 9).top
        ++ pivots "latch" latchPivot 0.2 False (layer 7).z (layer 7).top
        ++ pivots "all_or_nothing" nothingPivot 0.2 False (layer 8).z (layer 8).top
        ++ pivots "cam" camPivot 0.2 False (layer 8).z (layer 8).top
        ++ pivots "isolation" isolationPivot 0.2 False (layer 1).z (layer 2).top
        ++ List.concat (List.indexedMap (\i p -> pivots ("selector_pin_" ++ String.fromInt (i + 1)) p 0.16 False 5.75 6.12) fixedPins)
