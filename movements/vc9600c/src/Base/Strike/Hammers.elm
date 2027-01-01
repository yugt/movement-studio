module Base.Strike.Hammers exposing (Hammer, cliff, gongPoint, hammers, items, pivotList, tipAt)

{-| Four hammers, each on its own arbor with a lifting pallet at the shaft, two springs and two stops, and
the four gongs in the case recess. A back hammer's arbor carries its head through the main plate.
-}

import Base.Strike.Geometry exposing (..)
import Base.Strike.Kinematics as Kinematics exposing (Tooth)
import Cad.Solid exposing (Solid(..))
import Finish
import Gear
import Model exposing (Evidence(..), Pivot, Pose, State)


type alias Band =
    { z : Float, top : Float }


{-| `number` 1 is the highest note. `head` is the head's distance from the watch centre, `branch` picks the
side of the shaft its pallet reaches. Bands: the pallet's teeth, the tail above or below them, the gong.
-}
type alias Hammer =
    { number : Int
    , note : String
    , axis : Point
    , head : Float
    , branch : Float
    , pallet : Band
    , tail : Band
    , gong : Band
    , back : Bool
    }


centre : Point
centre =
    ( 0, 0 )


hammers : List Hammer
hammers =
    [ Hammer 1 "G sharp" (polar centre 13 204.5) 15.3 1 { z = 6.46, top = 6.95 } (bandOf 3) { z = 5.08, top = 5.38 } True
    , Hammer 2 "F sharp" (polar centre 13.5 200) 16.2 -1 (bandOf 3) (bandOf 4) { z = 6.17, top = 6.47 } False
    , Hammer 3 "E" (polar centre 13.5 165) 16.2 1 (bandOf 2) (bandOf 1) { z = 5.85, top = 6.15 } False
    , Hammer 4 "B" (polar centre 12.6 142.5) 15.2 -1 { z = 5.78, top = 6.1 } (bandOf 2) { z = 4.7, top = 5 } True
    ]


bandOf : Int -> Band
bandOf i =
    let
        l =
            layer i
    in
    { z = l.z, top = l.top }


{-| Shaft radius of a pallet's tip and of its pivot.
-}
tipRadius : Float
tipRadius =
    2.7


pivotRadius : Float
pivotRadius =
    3.6


{-| Direction in degrees from the shaft of a hammer's pallet: where its tail is tangent to the tip circle.
-}
tipAt : Hammer -> Float
tipAt h =
    angleOf shaft h.axis + h.branch * acos (tipRadius / distance shaft h.axis) * 180 / pi


type alias Frame =
    { tip : Point
    , elbow : Point
    , out : Point
    , side : Point
    , reach : Float
    , sense : Float
    , lift : Float
    , gap : Float
    , overshoot : Float
    }


{-| `out` is the radial direction of the arm, `side` where the gong lies: away from the lift.
-}
frame : Hammer -> Frame
frame h =
    let
        tip =
            polar shaft tipRadius (tipAt h)

        out =
            unit h.axis

        sense =
            swing h.axis shaft tip

        reach =
            h.head - distance centre h.axis

        -- The tooth moves the tip out by its engagement of 0.5.
        lift =
            (Kinematics.tipRadius - tipRadius) / distance h.axis tip

        gap =
            0.12
    in
    { tip = tip
    , elbow = polar shaft pivotRadius (tipAt h)
    , out = out
    , side = scale -sense (perp out)
    , reach = reach
    , sense = sense
    , lift = lift
    , gap = gap
    , overshoot = gap / (reach + 0.36) / lift
    }


{-| Rotation of a hammer about its axis.
-}
angle : Hammer -> State -> Float
angle h state =
    let
        f =
            frame h
    in
    f.sense * f.lift * Kinematics.hammerSwing (need h) f.overshoot h.number state.strike



-- The pallet on the teeth


{-| The nib's half widths at its tip and at its pivot.
-}
nib : { tip : Float, elbow : Float }
nib =
    { tip = 0.035, elbow = 0.12 }


{-| Points round the nib and along both flanks, as far out as a tooth can reach, at rest.
-}
edge : Hammer -> List Point
edge h =
    let
        f =
            frame h

        out =
            unit (minus f.elbow f.tip)

        length =
            distance f.tip f.elbow

        flank u side =
            add f.tip (add (scale u out) (scale (side * (nib.tip + (nib.elbow - nib.tip) * u / length)) (perp out)))
    in
    f.tip
        :: List.concatMap (\i -> [ flank (toFloat i * 0.04) -1, flank (toFloat i * 0.04) 1 ]) (List.range 0 16)


turnedBy : Float -> Point -> Point -> Point
turnedBy a c p =
    let
        ( x, y ) =
            minus p c
    in
    add c ( x * cos a - y * sin a, x * sin a + y * cos a )


{-| Degrees of a point's direction from the shaft beyond the pallet's.
-}
past : Hammer -> Point -> Float
past h p =
    let
        a =
            angleOf shaft p - tipAt h
    in
    a - 360 * toFloat (round (a / 360))


{-| Where a tooth's cliff stands behind its release angle: just beyond the raised nib.
-}
cliff : Int -> Float
cliff number =
    hammers
        |> List.filter (\h -> h.number == number)
        |> List.map
            (\h ->
                let
                    f =
                        frame h
                in
                -- the nib swings sideways a little as the hammer moves: take the furthest
                List.concatMap (\lift -> List.map (turnedBy (f.sense * f.lift * lift) h.axis) (edge h))
                    [ -0.5, 0, 0.5, 1, 1.2 ]
                    |> List.filter (\p -> distance shaft p <= Kinematics.tipRadius)
                    |> List.map (past h)
                    |> List.maximum
                    |> Maybe.withDefault 0
                    |> (+) 0.05
            )
        |> List.head
        |> Maybe.withDefault 0


{-| The hammer's position, in full lifts, at which its pallet rides on a tooth whose piece stands at `angle`:
the least at which no point of the nib is inside the tooth and the tooth's corner is not inside the nib.
-}
need : Hammer -> Tooth -> Float -> Float
need h =
    let
        f =
            frame h

        from =
            cliff h.number

        points =
            edge h

        out =
            unit (minus f.elbow f.tip)

        length =
            distance f.tip f.elbow

        cut t behind lift =
            let
                turn =
                    f.sense * f.lift * lift

                corner =
                    minus (turnedBy -turn h.axis (polar shaft Kinematics.tipRadius (tipAt h + from - behind))) f.tip

                u =
                    dot corner out

                inNib =
                    u > 0 && u < length && abs (dot corner (perp out)) < nib.tip + (nib.elbow - nib.tip) * u / length

                inTooth p =
                    let
                        q =
                            turnedBy turn h.axis p
                    in
                    distance shaft q < Kinematics.profile from t (past h q + behind) - 0.001
            in
            inNib || List.any inTooth points

        least t behind low high n =
            if n == 0 then
                high

            else if cut t behind ((low + high) / 2) then
                least t behind ((low + high) / 2) high (n - 1)

            else
                least t behind low ((low + high) / 2) (n - 1)
    in
    \t angle_ ->
        let
            behind =
                angle_ - t.release
        in
        if behind <= 0 || behind > t.width + 3 || not (cut t behind 0) then
            0

        else
            least t behind 0 1.8 14


{-| The point `d` out along the arm and `s` towards the gong.
-}
spot : Hammer -> Float -> Float -> Point
spot h d s =
    let
        f =
            frame h
    in
    add h.axis (add (scale d f.out) (scale s f.side))


{-| Middle of the face of the head that meets the gong.
-}
gongPoint : Hammer -> Point
gongPoint h =
    spot h (frame h).reach 0.3


springs : Hammer -> { z : Float, top : Float, base : Float, baseTop : Float }
springs h =
    if h.back then
        { z = 1.92, top = 2.07, base = 1.83, baseTop = 1.92 }

    else if h.gong.z < 6 then
        { z = 6.3, top = 6.45, base = 6.45, baseTop = 6.54 }

    else
        { z = 5.9, top = 6.05, base = 5.8, baseTop = 5.9 }


arm : Hammer -> Band
arm h =
    if h.back then
        { z = 2.35, top = 2.67 }

    else
        h.gong


arbor : Hammer -> Band
arbor h =
    if h.back then
        { z = 2.2, top = max h.tail.top h.pallet.top }

    else
        { z = min h.tail.z h.gong.z, top = max h.tail.top h.gong.top }


pinDistance : Hammer -> Float
pinDistance h =
    0.4 * (frame h).reach


id : Hammer -> String -> String
id h what =
    what ++ "_" ++ String.fromInt h.number


name : Hammer -> String -> String
name h what =
    what ++ ", hammer " ++ String.fromInt h.number ++ " (" ++ h.note ++ ")"


{-| The tail is bowed out to pass the tips of the teeth.
-}
bend : Hammer -> Point
bend h =
    let
        to =
            angleOf shaft h.axis

        turn =
            tipAt h - to |> (\a -> a - 360 * toFloat (round (a / 360)))
    in
    polar shaft 3.85 (to + turn / 2)


body : Hammer -> Solid
body h =
    let
        f =
            frame h

        a =
            arm h

        s =
            springs h

        weight =
            ( spot h (0.7 * f.reach) 0, 0.2 )

        head =
            [ spot h (f.reach - 0.35) -0.3, spot h (f.reach + 0.35) -0.3, spot h (f.reach + 0.35) 0.3, spot h (f.reach - 0.35) 0.3 ]

        -- A back head stands on a thin post that passes the chronograph's lever as the hammer swings.
        top =
            if h.back then
                h.gong

            else
                a

        pinBand =
            if s.z < a.z then
                ( s.z, a.z + 0.05 )

            else
                ( a.top - 0.05, s.top )
    in
    Gear.union
        [ tube h.axis 0 0.3 (arbor h).z (arbor h).top
        , Gear.plate
            { outline = box h.axis 0.66 (spot h (f.reach - 0.15) 0) 0.52
            , holes = []
            , bores = [ weight ]
            , z = a.z
            , height = a.top - a.z
            }
        , prism top.z top.top head
        , pin (spot h f.reach 0) 0.2 a.z top.top
        , Gear.lever
            { path = [ ( h.axis, 0.5 ), ( bend h, 0.3 ), ( f.elbow, 0.3 ) ]
            , bores = [ ( f.elbow, 0.09 ) ]
            , z = h.tail.z
            , height = h.tail.top - h.tail.z
            }
        , pin (spot h (pinDistance h) 0) 0.12 (Tuple.first pinBand) (Tuple.second pinBand)
        ]


pallet : Hammer -> Solid
pallet h =
    let
        f =
            frame h

        -- The pin reaches from the pallet's plane into the tail's.
        ( z, top ) =
            if h.tail.z > h.pallet.z then
                ( h.pallet.top - 0.02, h.tail.top )

            else
                ( h.tail.z, h.pallet.z + 0.02 )
    in
    Gear.union
        [ prism h.pallet.z h.pallet.top (box f.elbow 0.24 f.tip 0.07)
        , pin f.elbow 0.09 z top
        ]


{-| A pallet folds about its pivot to let the teeth fall past.
-}
palletPose : Hammer -> State -> Pose
palletPose h state =
    let
        f =
            frame h
    in
    Model.compose (Model.turn h.axis (angle h state))
        (Model.turn f.elbow (-f.sense * degrees 75 * Kinematics.palletFold state.strike))


{-| 1 if a spring's foot is towards the shaft end of the arm from its pin, -1 if towards the head. Hammer 2's
striking spring and hammer 3's return spring run from the head's side: at the other end the first would stand
in the main plate's slot for hammer 1 and the second's boss in the sweep of the shaft's pieces.
-}
footSide : Hammer -> Float -> Float
footSide h way =
    if (h.number == 2 && way > 0) || (h.number == 3 && way < 0) then
        -1

    else
        1


{-| Foot of a spring, set off to the side of the arm so that the arbor's jewel and boss pass beside the strip.
-}
springFoot : Hammer -> Float -> Point
springFoot h way =
    spot h
        (pinDistance h - footSide h way * springLength h way)
        (-way
            * (if footSide h way > 0 then
                0.8

               else if h.number == 2 then
                0.45

               else
                -- outside the arm's rebound
                0.53
              )
        )


{-| From foot to pin. On the head's side the foot stops short of the isolation lever (hammer 2) and of the
gong's straight length (hammer 3).
-}
springLength : Hammer -> Float -> Float
springLength h way =
    if footSide h way > 0 then
        1.2

    else if h.number == 2 then
        0.75

    else
        0.45


{-| `way` is 1 for the spring that throws the hammer (it feels the lift) and -1 for the return spring.
-}
spring : Hammer -> Float -> Solid
spring h way =
    let
        s =
            springs h

        d =
            pinDistance h

        -- `side` points at the gong, so the lift goes the other way.
        off =
            -way * 0.18

        side =
            footSide h way

        bend_ =
            spot h (d - side * 0.15) off

        free =
            spot h
                (d
                    + (if side > 0 then
                        0.8

                       else
                        -0.4
                      )
                )
                off
    in
    Gear.union
        [ prism s.z s.top (box (springFoot h way) 0.16 bend_ 0.12)
        , prism s.z s.top (box bend_ 0.12 free 0.1)
        , pin (springFoot h way) 0.15 s.z s.top
        ]


springPose : Hammer -> Float -> State -> Pose
springPose h way state =
    let
        f =
            frame h

        -- The pin's travel across the arm, counter-clockwise of `out`.
        travel =
            angle h state * pinDistance h

        pushing =
            way * travel * f.sense > 0
    in
    if pushing then
        Model.turn (springFoot h way) (travel / (footSide h way * springLength h way))

    else
        Model.still


stopPoint : Hammer -> Float -> Point
stopPoint h way =
    spot h
        (pinDistance h
            + (if way > 0 then
                0.45

               else
                0.7
              )
        )
        (-way * 0.04)


stops : Hammer -> Solid
stops h =
    let
        s =
            springs h
    in
    Gear.union
        [ prism s.base s.baseTop (box (stopPoint h 1) 0.2 (stopPoint h -1) 0.2)
        , pin (stopPoint h 1) 0.08 (min s.base s.z) (max s.baseTop s.top)
        , pin (stopPoint h -1) 0.08 (min s.base s.z) (max s.baseTop s.top)
        ]



-- Gongs


{-| The struck length lies beside the arm's radius, `offset` towards the gong side.
-}
offset : Float
offset =
    0.3 + 0.12 + 0.25


ringRadius : Float
ringRadius =
    18.85


{-| Direction in degrees from the centre where a gong's straight length meets its arc.
-}
elbowAt : Hammer -> Float
elbowAt h =
    let
        ( x, y ) =
            spot h (sqrt (ringRadius ^ 2 - offset ^ 2) - distance centre h.axis) offset
    in
    atan2 y x * 180 / pi |> (\a -> a - 360 * toFloat (floor (a / 360)))


{-| Where the heels are held. The arcs leave it clockwise, clear of the crown at 3 o'clock.
-}
heel : Float
heel =
    350


gong : Hammer -> Solid
gong h =
    let
        from =
            elbowAt h

        straight =
            box (spot h (h.head - 1 - distance centre h.axis) offset) 0.5 (spot h (ringRadius - distance centre h.axis) offset) 0.5
    in
    Gear.union
        [ prism h.gong.z h.gong.top (arc centre (ringRadius + 0.25) (from - 0.7) heel ++ List.reverse (arc centre (ringRadius - 0.25) (from - 0.7) heel))
        , prism h.gong.z h.gong.top straight
        ]


holder : Solid
holder =
    prism 4.7 6.47 (arc centre 19.7 (heel - 4) (heel + 3) ++ List.reverse (arc centre (ringRadius + 0.26) (heel - 4) (heel + 3)))


hammerItems : Hammer -> List Item
hammerItems h =
    let
        f =
            frame h

        a =
            arm h

        turned state =
            Model.turn h.axis (angle h state)

        level =
            if h.back then
                2

            else
                4

        part =
            item level
    in
    [ moving turned
        (part Finish.steel Patent "CH719609B1; the back pair's place after ablo_WW25-14" (id h "hammer") (name h "Hammer") (body h))
    , moving turned
        (part Finish.gold Photo "gold weights on steel hammers, reported by SJX; shape inferred" (id h "weight") (name h "Gold weight") (pin (spot h (0.7 * f.reach) 0) 0.2 a.z a.top))
    , moving (palletPose h) (part Finish.steel Inferred "the pallet that gives way on the fall" (id h "pallet") (name h "Lifting pallet") (pallet h))
    , moving (springPose h 1) (part Finish.steel Patent "CH719609B1 (11)" (id h "spring") (name h "Striking spring") (spring h 1))
    , moving (springPose h -1) (part Finish.steel Patent "CH719609B1 (13)" (id h "return_spring") (name h "Return spring") (spring h -1))
    , fixed (part Finish.brushed Patent "CH719609B1 (15, 17, 19)" (id h "stops") (name h "Stop piece") (stops h))
    , fixed (item 3 Finish.gold Patent "CH719664B1; section and path inferred" (id h "gong") (name h "Gong") (gong h))
    ]


items : List Item
items =
    List.concatMap hammerItems hammers
        ++ [ fixed (item 3 Finish.steel Patent "CH719664B1 (11)" "gong_holder" "Gong holder" holder) ]


pivotList : List Pivot
pivotList =
    List.concatMap
        (\h ->
            let
                s =
                    springs h
            in
            pivots (id h "hammer") h.axis 0.3 True (arbor h).z (arbor h).top
                ++ pivots (id h "spring") (springFoot h 1) 0.15 False s.z s.top
                ++ pivots (id h "return_spring") (springFoot h -1) 0.15 False s.z s.top
        )
        hammers
