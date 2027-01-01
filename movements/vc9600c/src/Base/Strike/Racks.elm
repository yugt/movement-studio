module Base.Strike.Racks exposing
    ( Feeler
    , centreAxis
    , centreTurn
    , hourFeeler
    , hourSnail
    , items
    , leverAxis
    , minuteFeeler
    , minuteSnail
    , phases
    , pivotList
    , quarterFeeler
    , quarterSnail
    , snailOutline
    , starAxis
    , starTurn
    , surpriseOutline
    , tipAt
    )

{-| The release lever with its rack, link and bell crank; the three feelers; and the snails they read.
A snail's steps are computed from where the feeler's beak is when its rack has fallen that far.
-}

import Base.Strike.Geometry exposing (..)
import Base.Strike.Kinematics as Kinematics
import Cad.Solid exposing (Solid(..))
import Finish
import Gear
import Model exposing (Evidence(..), Pivot, Pose, State)


centreAxis : Point
centreAxis =
    ( 0, 0 )


{-| Axis of the release lever and the hour feeler: a sector of 147 on the pinion of 18.
-}
leverAxis : Point
leverAxis =
    polar shaft 9.9 -54


starAxis : Point
starAxis =
    ( -4.3, -2.6 )


{-| A feeler turns about `axis`; its beak reads the snail about `about`. `rest` is the tip at no fall,
`angle n` its turn in degrees when the snail stops it for reading `n`.
-}
type alias Feeler =
    { axis : Point, about : Point, rest : Point, elbow : Point, angle : Int -> Float }


{-| Places the beak so that at reading `mid` it stands where its path runs towards the snail's axis, at
radius `radius` from it. `reach` is the length of the beak.
-}
feeler : { axis : Point, about : Point, radius : Float, mid : Int, reach : Float, angle : Int -> Float } -> Feeler
feeler f =
    let
        d =
            distance f.axis f.about

        off =
            asin (f.radius / d) * 180 / pi

        tangent side =
            polar f.axis (sqrt (d * d - f.radius * f.radius)) (angleOf f.axis f.about + side * off)

        inward side =
            dot (perp (minus (tangent side) f.axis)) (minus f.about (tangent side)) > 0

        atMid =
            tangent
                (if inward 1 then
                    1

                 else
                    -1
                )

        back =
            rotate f.axis -(f.angle f.mid)
    in
    { axis = f.axis
    , about = f.about
    , rest = back atMid
    , elbow = back (along atMid f.about -f.reach)
    , angle = f.angle
    }


{-| `angle` in degrees.
-}
rotate : Point -> Float -> Point -> Point
rotate at angle p =
    polar at (distance at p) (angleOf at p + angle)


tipAt : Feeler -> Float -> Point
tipAt f angle =
    rotate f.axis angle f.rest


quarterFeeler : Feeler
quarterFeeler =
    feeler
        { axis = polar shaft 9.8 38
        , about = centreAxis
        , radius = 2.4
        , mid = 2
        , reach = 2
        , angle = \q -> (toFloat (4 * q * 7) + 14) * Kinematics.rackRatioQuarter
        }


minuteFeeler : Feeler
minuteFeeler =
    feeler
        { axis = polar shaft 8.4 40
        , about = centreAxis
        , radius = 2.8
        , mid = 7
        , reach = 2
        , angle = \m -> (toFloat (m * 6) + 14) * Kinematics.rackRatioMinute
        }


{-| The hour feeler moves with the lever until the snail stops it; the lever goes on by its lost motion.
-}
hourFeeler : Feeler
hourFeeler =
    feeler
        { axis = leverAxis
        , about = starAxis
        , radius = 1.8
        , mid = 6
        , reach = 1.4
        , angle = \h -> (110 + 10 * toFloat h) * Kinematics.leverRatio
        }



-- Snails


{-| A snail of `sectors` equal steps of time, at angle zero. `read i` is the reading in step `i`.
`lead` is where in its step the beak stands at angle zero: 0.5 for the turning centre arbor, which then
reads mid-step half way through its minute, 0 for the star, which jumps from step to step.
-}
snailOutline : Feeler -> Int -> Float -> (Int -> Int) -> List Point
snailOutline f sectors lead read =
    let
        width =
            360 / toFloat sectors

        at i =
            tipAt f (f.angle (read (modBy sectors i)))

        middle i =
            angleOf f.about (at i)
                |> (\a ->
                        -- Keep azimuths next to the first one.
                        let
                            first =
                                angleOf f.about (tipAt f (f.angle (read 0)))
                        in
                        a - 360 * toFloat (round ((a - first) / 360)) + (toFloat i + lead) * width
                   )

        step i =
            let
                from =
                    if i == 0 then
                        (middle (sectors - 1) - 360 + middle 0) / 2

                    else
                        (middle (i - 1) + middle i) / 2

                to =
                    if i == sectors - 1 then
                        (middle i + middle 0 + 360) / 2

                    else
                        (middle i + middle (i + 1)) / 2
            in
            arc f.about (distance f.about (at i) - 0.012) (from + 0.01) (to - 0.01)
    in
    List.concatMap step (List.range 0 (sectors - 1))


quarterSnail : List Point
quarterSnail =
    snailOutline quarterFeeler 60 0.5 (\n -> n // 15)


minuteSnail : List Point
minuteSnail =
    snailOutline minuteFeeler 60 0.5 (modBy 15)


hourSnail : List Point
hourSnail =
    snailOutline hourFeeler 12 0 (\h -> modBy 12 (h + 11) + 1)


{-| The four arms of the surprise: the outline of step 0 of each quarter, drawn with the snail retracted.
-}
surpriseOutline : Int -> List Point
surpriseOutline quarter =
    let
        tip =
            tipAt minuteFeeler (minuteFeeler.angle 0)

        middle =
            angleOf centreAxis tip + 6 * (toFloat (15 * quarter) + 0.5)

        r =
            distance centreAxis tip - 0.012
    in
    arc centreAxis r (middle - 2.9) (middle + 2.9) ++ arc centreAxis 1.2 (middle + 4) (middle - 4)


{-| Hours and minutes of the civil time, as turns of the centre arbor and of the star.
-}
centreTurn : State -> Float
centreTurn state =
    let
        minutes =
            state.civil * 1440

        inHour =
            minutes - 60 * toFloat (floor (minutes / 60))
    in
    degrees (-6 * inHour)


starTurn : State -> Float
starTurn state =
    degrees (-30 * toFloat (modBy 12 (floor (state.civil * 24 + 1.0e-6))))


surpriseTurn : State -> Float
surpriseTurn state =
    centreTurn state
        + (if modBy 15 (floor (state.civil * 1440 + 1.0e-6)) == 0 then
            degrees -6

           else
            0
          )


{-| The turning parts are modelled as they stand at `Model.rest`.
-}
standing : List Point -> List Point
standing =
    List.map (rotate centreAxis (centreTurn Model.rest * 180 / pi))


starStanding : List Point -> List Point
starStanding =
    List.map (rotate starAxis (starTurn Model.rest * 180 / pi))


stack : Int -> List Point -> Solid
stack i outline =
    plate (layer i).z (layer i).top [ ( centreAxis, 0.95 ) ] (standing outline)


{-| Finger that steps the hour star: at the full hour it points at the star.
-}
starFinger : Solid
starFinger =
    let
        l =
            layer 3

        a =
            angleOf centreAxis starAxis
    in
    Gear.union
        [ tube centreAxis 0.95 1.25 l.z l.top
        , prism l.z l.top (standing (box (polar centreAxis 1.1 a) 0.5 (polar centreAxis 3.22 a) 0.1))
        ]


minuteSnailSolid : Solid
minuteSnailSolid =
    Gear.union
        (stack 7 minuteSnail
            :: List.map (\at -> pin at 0.07 (layer 7).top (layer 8).top) (standing [ polar centreAxis 1.16 45 ])
        )


surprise : Solid
surprise =
    let
        l =
            layer 8

        slot =
            arc centreAxis 1.25 39 55 ++ arc centreAxis 1.07 55 39

        -- The meander spring, in one piece with the surprise, between two arms.
        meander =
            List.map2 Tuple.pair
                (standing (List.map (\( r, a ) -> polar centreAxis r a) [ ( 1.3, 130 ), ( 1.72, 136 ), ( 1.4, 144 ), ( 1.72, 152 ), ( 1.4, 160 ) ]))
                [ 0.1, 0.08, 0.08, 0.08, 0.14 ]
    in
    Gear.union
        (Gear.plate
            { outline = standing (arc centreAxis 1.36 0 180 ++ arc centreAxis 1.36 184 356)
            , holes = [ standing slot ]
            , bores = [ ( centreAxis, 0.95 ) ]
            , z = l.z
            , height = l.top - l.z
            }
            :: Gear.lever { path = meander, bores = [], z = l.z, height = l.top - l.z }
            :: List.map (surpriseOutline >> standing >> prism l.z l.top) (List.range 0 3)
        )


centreSleeve : Solid
centreSleeve =
    tube centreAxis 0.7 0.95 (layer 3).z (layer 8).top


hourStar : Solid
hourStar =
    let
        l =
            layer 3
    in
    Gear.star
        { at = starAxis
        , z = l.z
        , height = l.top - l.z
        , points = 12
        , tip = 1.9
        , root = 1.55
        , phase = degrees (angleOf starAxis centreAxis + 15) + starTurn Model.rest
        , bore = 0.3
        }


hourSnailSolid : Solid
hourSnailSolid =
    plate (layer 4).z (layer 4).top [ ( starAxis, 0.3 ) ] (starStanding hourSnail)


hourStud : Solid
hourStud =
    pin starAxis 0.3 (layer 3).z (layer 4).top



-- Racks


{-| A beak on an arm from the feeler's axis: it points at the snail and is narrow enough to enter a step.
-}
beak : Feeler -> Float -> Float -> List Solid
beak f z top =
    [ prism z top (box f.elbow 0.1 f.rest 0.04)
    , prism z top (box f.axis 0.8 f.elbow 0.36)
    , pin f.elbow 0.18 z top
    ]


{-| A toothed rim of a wheel of `teeth` about `axis`, over the directions `from` to `to` in degrees.
-}
sectorRim : Point -> Int -> Float -> Float -> Float -> Float -> List Point
sectorRim axis teeth module_ phase from to =
    let
        mid =
            (from + to) / 2

        turn a =
            a - 360 * toFloat (round ((a - mid) / 360))

        inner =
            module_ * toFloat teeth / 2 - 0.5
    in
    (Gear.toothOutline { teeth = teeth, module_ = module_, phase = phase } axis
        |> List.map (\p -> ( turn (angleOf axis p), p ))
        |> List.filter (\( a, _ ) -> a > from && a < to)
        |> List.sortBy Tuple.first
        |> List.map Tuple.second
    )
        ++ arc axis inner to from


type alias Gearing =
    { axis : Point, teeth : Int, module_ : Float, ratio : Float }


{-| Rim phase (a tooth towards the shaft) and the pinion's phase that meshes with it.
-}
rimPhase : Point -> Float
rimPhase axis =
    degrees (angleOf axis shaft)


pinionPhase : Gearing -> Int -> Float
pinionPhase g leaves =
    Gear.meshPhase { at = g.axis, teeth = g.teeth, phase = rimPhase g.axis } { at = shaft, teeth = leaves }


leverGear : Gearing
leverGear =
    { axis = leverAxis, teeth = 147, module_ = 0.12, ratio = Kinematics.leverRatio }


quarterGear : Gearing
quarterGear =
    { axis = quarterFeeler.axis, teeth = 172, module_ = 0.1, ratio = Kinematics.rackRatioQuarter }


minuteGear : Gearing
minuteGear =
    { axis = minuteFeeler.axis, teeth = 144, module_ = 0.1, ratio = Kinematics.rackRatioMinute }


phases : { quarter : Float, minute : Float, winding : Float }
phases =
    { quarter = pinionPhase quarterGear 24, minute = pinionPhase minuteGear 24, winding = pinionPhase leverGear 18 }


{-| A rim on an arm from the axis. `before` degrees of the rim lie clockwise of the line to the shaft.
-}
rim : Gearing -> Float -> Float -> Float -> Float -> List Solid
rim g z top before after =
    let
        a =
            angleOf g.axis shaft

        r =
            g.module_ * toFloat g.teeth / 2
    in
    [ prism z top (sectorRim g.axis g.teeth g.module_ (rimPhase g.axis) (a - before) (a + after))
    , prism z top (box g.axis 0.8 (polar g.axis (r - 0.3) (a - before / 2)) 0.4)
    ]


rack : Feeler -> Gearing -> Int -> Float -> Solid
rack f g i before =
    let
        l =
            layer i

        hub =
            tube f.axis 0.22 0.55 l.z l.top

        pieces =
            rim g l.z l.top before 7
                ++ beak f
                    l.z
                    (if i == 7 then
                        (layer 8).top

                     else
                        l.top
                    )
    in
    Cut (Fuse (hub :: pieces)) [ pin f.axis 0.22 (l.z - 0.1) (l.top + 0.3) ]


{-| Pin of the parallelogram from the lever to the bell crank, as an offset from either axis.
-}
crank : Point
crank =
    ( 0, 2 )


bellAxis : Point
bellAxis =
    ( 9.7, -8.8 )


{-| Where the slide's nib bears on the bell crank, at 139 degrees clockwise from 12.
-}
slideEnd : Point
slideEnd =
    polar ( 0, 0 ) 17.4 -49


releaseLever : Solid
releaseLever =
    let
        l =
            layer 9

        pieces =
            rim leverGear l.z l.top 37 17
                ++ [ tube leverAxis 0 0.6 l.z l.top
                   , prism l.z l.top (box leverAxis 0.7 (add leverAxis crank) 0.5)
                   , tube (add leverAxis crank) 0 0.3 l.z l.top
                   , pin (add leverAxis crank) 0.18 (layer 8).z l.top
                   ]
    in
    Cut (Fuse pieces) [ pin leverAxis 0.22 (l.z - 0.1) (l.top + 0.1) ]


bellCrank : Solid
bellCrank =
    let
        l =
            layer 9

        p =
            add bellAxis crank
    in
    Gear.union
        -- The slide's face bears on the round end; the neck behind it stays clear of that face.
        [ Gear.lever
            { path = [ ( p, 0.55 ), ( bellAxis, 1 ), ( along slideEnd bellAxis 0.45, 0.34 ), ( slideEnd, 0.6 ) ]
            , bores = [ ( bellAxis, 0.22 ) ]
            , z = l.z
            , height = l.top - l.z
            }
        , pin p 0.18 (layer 8).z l.top
        ]


link : Solid
link =
    let
        l =
            layer 8

        a =
            add leverAxis crank

        b =
            add bellAxis crank
    in
    Gear.lever
        { path = [ ( a, 0.62 ), ( ( -3, -5.95 ), 0.42 ), ( ( 3, -6.2 ), 0.42 ), ( ( 7.2, -6.75 ), 0.42 ), ( b, 0.62 ) ]
        , bores = [ ( a, 0.18 ), ( b, 0.18 ) ]
        , z = l.z
        , height = l.top - l.z
        }


windingPinion : Solid
windingPinion =
    let
        l =
            layer 9
    in
    plate l.z l.top [ ( shaft, 0.35 ) ] (Gear.toothOutline { teeth = 18, module_ = 0.12, phase = phases.winding } shaft)



-- Motion


leverTurn : State -> Float
leverTurn state =
    degrees ((Kinematics.motion state.strike).shaft * Kinematics.leverRatio)


rackTurn : Gearing -> (Kinematics.Motion -> Float) -> State -> Pose
rackTurn g piece state =
    Model.turn g.axis (degrees (piece (Kinematics.motion state.strike) * g.ratio))


hourFeelerPose : State -> Pose
hourFeelerPose state =
    let
        stop =
            case state.strike of
                Just s ->
                    hourFeeler.angle s.hours

                Nothing ->
                    0

        lever =
            (Kinematics.motion state.strike).shaft * Kinematics.leverRatio
    in
    Model.turn leverAxis (degrees (clamp 0 stop lever))


linkPose : State -> Pose
linkPose state =
    let
        a =
            leverTurn state

        ( x, y ) =
            crank
    in
    Model.shift (x * cos a - y * sin a - x) (x * sin a + y * cos a - y)



-- Assembly


items : List Item
items =
    let
        part =
            item 5

        centred turn =
            \s -> Model.turn centreAxis (turn s - turn Model.rest)

        starred s =
            Model.turn starAxis (starTurn s - starTurn Model.rest)
    in
    [ moving (\s -> Model.turn shaft -(degrees (Kinematics.motion s.strike).shaft))
        (part Finish.steel Patent "CH719884A2 (14)" "winding_pinion" "Winding pinion" windingPinion)
    , moving (\s -> Model.turn leverAxis (leverTurn s))
        (part Finish.steel Patent "CH719884A2 (10, 102)" "release_lever" "Release lever with winding rack" releaseLever)
    , moving linkPose
        (part Finish.steel Inferred "carries the slide's push past the tourbillon" "release_link" "Release link" link)
    , moving (\s -> Model.turn bellAxis (leverTurn s))
        (part Finish.steel Inferred "lies under the slide at 139 degrees" "bell_crank" "Release bell crank" bellCrank)
    , moving (rackTurn quarterGear .quarter)
        (part Finish.steel Patent "CH719884A2 (60, 600, 602)" "quarter_rack" "Quarter feeler and rack" (rack quarterFeeler quarterGear 5 20))
    , moving (rackTurn minuteGear .minute)
        (part Finish.steel Patent "CH719884A2 (110, 1100, 1102)" "minute_rack" "Minute feeler and rack" (rack minuteFeeler minuteGear 7 21))
    , moving hourFeelerPose
        (part Finish.blued
            Patent
            "CH719884A2 (104, 106)"
            "hour_feeler"
            "Hour feeler"
            (Cut (Fuse (tube leverAxis 0 0.55 (layer 4).z (layer 4).top :: beak hourFeeler (layer 4).z (layer 4).top))
                [ pin leverAxis 0.22 5.8 7 ]
            )
        )
    , moving (centred centreTurn)
        (part Finish.steel Inferred "carries the snails on the centre arbor" "snail_sleeve" "Snail sleeve" centreSleeve)
    , moving (centred centreTurn)
        (part Finish.steel Inferred "steps the hour star once an hour" "star_finger" "Star finger" starFinger)
    , moving (centred centreTurn)
        (part Finish.steel Patent "CH719884A2 (65); steps computed from the feeler" "quarter_snail" "Quarter snail" (stack 5 quarterSnail))
    , moving (centred centreTurn)
        (part Finish.steel Patent "CH719883B1 (120, 1200)" "minute_snail" "Minute snail, four arms" minuteSnailSolid)
    , moving (centred surpriseTurn)
        (part Finish.blued Patent "CH719883B1 (200, 2002, 2004)" "surprise" "Surprise with meander spring" surprise)
    , moving starred
        (part Finish.brushed Patent "CH719884A2 (44)" "hour_star" "Hour star" hourStar)
    , moving starred
        (part Finish.steel Patent "CH719884A2 (42); steps computed from the feeler" "hour_snail" "Hour snail" hourSnailSolid)
    , fixed (part Finish.steel Inferred "the star turns on it" "hour_stud" "Hour star stud" hourStud)
    ]


pivotList : List Pivot
pivotList =
    pivots "lever" leverAxis 0.22 False (layer 4).z (layer 9).top
        ++ pivots "quarter_rack" quarterFeeler.axis 0.22 False (layer 5).z (layer 5).top
        ++ pivots "minute_rack" minuteFeeler.axis 0.22 False (layer 7).z (layer 7).top
        ++ pivots "bell_crank" bellAxis 0.22 False (layer 9).z (layer 9).top
        ++ pivots "hour_star" starAxis 0.3 False (layer 3).z (layer 4).top
