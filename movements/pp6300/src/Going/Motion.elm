module Going.Motion exposing (dayNightTurn, fingerAt, parts, poses, step, tailEnd, zoneTurn)

{-| Motion work, second time zone and its day and night.

The cannon pinion is pressed on the centre arbor; the minute wheel turns the
hour wheel once in twelve hours and carries the wheel the crown will set. The
second zone has its own tube over the hour tube. A jumper on the hour wheel
holds its 12-point star, so that the tube goes with the hour hand and can be
stepped against it. Two pusher levers on the plate do the stepping: each has a
sliding finger that moves in between two points of a second star on the same
tube, carries the star past half a step and leaves the jumper to finish. A gear
on the tube turns the day and night disc once in 24 hours.

-}

import Cad.Solid exposing (Solid(..))
import Going.Follow as Follow
import Going.Gear as Gear
import Kit exposing (Point, polar, span)
import Kit.Lever
import Kit.Print as Print
import Kit.Wheel as Wheel
import Layout
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State exposing (State)


ours : String -> Part.Evidence
ours =
    Part.inferred


origin : Point
origin =
    ( 0, 0 )


minuteAt : Point
minuteAt =
    ( Layout.minute.x, Layout.minute.y )


settingAt : Point
settingAt =
    ( Gear.settingWheel.arbor.x, Gear.settingWheel.arbor.y )


dayNightAt : Point
dayNightAt =
    ( Layout.dayNight.x, Layout.dayNight.y )


{-| A staff standing on the time face of the plate.
-}
post : Point -> Float -> Float -> Solid
post at radius top =
    Kit.arbor at [ { radius = radius, from = 8.1, to = top } ]



-- Motion work


cannon : Solid
cannon =
    let
        w =
            Layout.cannonPinion

        tube =
            span w.z.low 11.7
    in
    Cut (Kit.union [ Gear.pinion w, Kit.disc origin tube 0.7 ])
        (Kit.drill tube [ ( origin, Layout.centre.staff ) ])


minute : Solid
minute =
    let
        whole =
            span Layout.minuteWheel.z.low Layout.minutePinion.z.high
    in
    Cut
        (Kit.union
            [ Wheel.spoked { bore = 0, spokes = 4, hub = 0.7, arm = 0.35, rim = 0.4 } Layout.minuteWheel
            , Kit.disc minuteAt whole 0.45
            , Gear.pinion Layout.minutePinion
            ]
        )
        (Kit.drill whole [ ( minuteAt, Layout.minute.staff ) ])


setting : Solid
setting =
    Cut (Gear.pinion Gear.settingWheel) (Kit.drill Gear.settingWheel.z [ ( settingAt, 0.25 ) ])


cockFoot : Point
cockFoot =
    ( 2.17, 7.06 )


{-| Holds the setting wheel from above: the strikework's rockers sweep the
plate under it, so its stud hangs from a cock on a post clear of them.
-}
settingCock : Solid
settingCock =
    Kit.union
        [ Kit.Lever.lever (span 9.9 10.05)
            { path = [ ( cockFoot, 0.3 ), ( settingAt, 0.35 ) ], bosses = [], holes = [] }
        , post cockFoot 0.3 10.05
        , Kit.arbor settingAt [ { radius = 0.25, from = 9.55, to = 9.95 } ]
        ]


{-| The hour wheel with its tube for the hour hand and the two pins on which
the jumper and its spring sit.
-}
hourWheel : Solid
hourWheel =
    let
        w =
            Layout.hourWheel

        tube =
            span w.z.low 11.45
    in
    Cut
        (Kit.union
            [ Gear.pinion w
            , Kit.disc origin tube 0.9
            , Kit.disc jumperPivot (span 10 10.24) 0.12
            , Kit.disc springFoot (span 10 10.24) 0.12
            ]
        )
        (Kit.drill tube [ ( origin, 0.72 ) ])



-- The star, its jumper


starLevel : Layout.Span
starLevel =
    span 10.12 10.24


{-| The jumper's star: a space stands at 12 when the hands and zone are at 0.
-}
star : List Point
star =
    Wheel.star origin { points = 12, tip = 2.1, root = 1.65, turn = degrees 105 }


pushStar : List Point
pushStar =
    Wheel.star origin { points = 12, tip = 1.6, root = 1.12, turn = degrees 105 }


jumperPivot : Point
jumperPivot =
    polar origin 2.75 (degrees 115)


jumperNose : Float -> Point
jumperNose swing =
    let
        ( qx, qy ) =
            jumperPivot

        ( nx, ny ) =
            ( 0, 1.86 )
    in
    Kit.add jumperPivot (Kit.rotate swing ( nx - qx, ny - qy ))


{-| The arm stays outside the star's points and reaches in only at its nose.
-}
jumperElbow : Point
jumperElbow =
    polar origin 2.46 (degrees 95)


noseRadius : Float
noseRadius =
    0.14


{-| The jumper's swing with the star turned by `angle` against the hour wheel;
positive is outwards.
-}
jumperSwing : Float -> Float
jumperSwing angle =
    let
        outline =
            List.map (Kit.rotate angle) star
    in
    Follow.settle { free = 0.5, deep = -0.25 } (\s -> Follow.clearance outline (jumperNose s) noseRadius)


jumper : Solid
jumper =
    Kit.Lever.lever starLevel
        { path = [ ( jumperPivot, 0.17 ), ( jumperElbow, 0.14 ), ( jumperNose 0, noseRadius ) ]
        , bosses = [ ( jumperPivot, 0.24 ) ]
        , holes = [ ( jumperPivot, 0.12 ) ]
        }


springFoot : Point
springFoot =
    polar origin 2.72 (degrees 62)


{-| Where the spring presses the jumper: on the back of its arm, near the elbow,
where the wire comes down to it from outside.
-}
springTouch : Point
springTouch =
    let
        ( qx, qy ) =
            jumperPivot

        ( nx, ny ) =
            jumperElbow

        ( mx, my ) =
            ( qx + (nx - qx) * 0.9, qy + (ny - qy) * 0.9 )

        long =
            sqrt ((nx - qx) ^ 2 + (ny - qy) ^ 2)

        -- Half widths of the arm and the wire, and a hair.
        aside =
            0.143 + 0.05 + 0.006
    in
    ( mx - (ny - qy) / long * aside, my + (nx - qx) / long * aside )


jumperSpring : Solid
jumperSpring =
    Cut
        (Kit.Lever.lever starLevel
            { path = [ ( springFoot, 0.07 ), ( polar origin 2.9 (degrees 80), 0.05 ), ( springTouch, 0.05 ) ]
            , bosses = [ ( springFoot, 0.2 ) ]
            , holes = []
            }
        )
        (Kit.drill starLevel [ ( springFoot, 0.12 ) ])


jumperSpringTurn : Float -> Float
jumperSpringTurn =
    pressed { pivot = jumperPivot, arm = jumperElbow, foot = springFoot, tip = springTouch }


{-| The second zone's tube with the jumper star, the 32-tooth gear and the
pushers' star.
-}
zoneTube : Solid
zoneTube =
    let
        prism z outline =
            Kit.prism z { outline = outline, windows = [], holes = [] }

        -- Up into the bore of the second zone's hand.
        tube =
            span starLevel.low 11.31
    in
    Cut
        (Kit.union
            [ prism starLevel star
            , Kit.disc origin tube 1.1
            , Gear.pinion Layout.secondZoneGear
            , prism (span 10.47 10.62) pushStar
            ]
        )
        (Kit.drill tube [ ( origin, 0.92 ) ])



-- Pushers


pusherLevel : Layout.Span
pusherLevel =
    span 10.47 10.62


type alias Pusher =
    { id : String
    , name : String
    , ahead : Bool
    , pivot : Point
    , finger : Float -- where the finger rests, as an angle at the centre
    , sweep : Float -- signed, clockwise for the hand to go forward
    , tail : List Point -- from the pivot to where the case's pusher presses
    , foot : Point -- the return spring's stud
    , touch : Point -- where the spring presses the tail
    }


plus : Pusher
plus =
    { id = "zone-plus"
    , name = "+"
    , ahead = True
    , pivot = ( -4.2, 8.0 )
    , finger = degrees 150
    , sweep = degrees -45
    , tail = [ ( -9.8, 8.7 ), ( -11.4, 13.4 ) ]
    , foot = ( -8.4, 5.6 )
    , touch = ( -8.4, 8.53 )
    }


minus : Pusher
minus =
    { id = "zone-minus"
    , name = "−"
    , ahead = False
    , pivot = ( -4.7, -6.5 )
    , finger = degrees 210
    , sweep = degrees 45
    , tail = [ ( -9.8, -8.7 ), ( -11.4, -13.4 ) ]
    , foot = ( -9.25, -2.5 )
    , touch = ( -8.4, -8.1 )
    }


outRadius : Float
outRadius =
    1.85


inRadius : Float
inRadius =
    1.36


fingerRadius : Float
fingerRadius =
    0.1


away : Point -> Point -> ( Float, Float )
away ( ax, ay ) ( bx, by ) =
    ( sqrt ((bx - ax) ^ 2 + (by - ay) ^ 2), atan2 (by - ay) (bx - ax) )


reach : Pusher -> ( Float, Float )
reach p =
    away p.pivot (polar origin outRadius p.finger)


{-| A point at a distance from the pivot along the lever at rest.
-}
onArm : Pusher -> Float -> Point
onArm p d =
    polar p.pivot d (Tuple.second (reach p))


smooth : Float -> Float -> Float -> Float
smooth from to x =
    let
        t =
            clamp 0 1 ((x - from) / (to - from))
    in
    t * t * (3 - 2 * t)


{-| How far round the finger is meant to be, as a part of its sweep, and at what
radius, at a part `p` of a press.
-}
path : Float -> { along : Float, radius : Float }
path p =
    { along = smooth 0.14 0.55 p - smooth 0.72 1 p
    , radius = outRadius - (outRadius - inRadius) * (smooth 0 0.14 p - smooth 0.55 0.66 p)
    }


{-| The finger's clearance from the pushers' star turned by `turned`.
-}
fingerGap : Float -> Float -> Float -> Float
fingerGap turned angle radius =
    Follow.clearance (List.map (Kit.rotate turned) pushStar) (polar origin radius angle) fingerRadius


{-| The angle the finger sweeps, from `at`, before a point of the star is in
its way. It may start above a point, and then slides off it first.
-}
lost : Pusher -> Float -> Float
lost p turned =
    let
        gap u =
            fingerGap turned (p.finger + signed p u) inRadius

        samples =
            List.map (\i -> toFloat i * degrees 0.5) (List.range 0 130)

        first free list =
            case list of
                u :: rest ->
                    if free && gap u < 0 then
                        narrow 20 (u - degrees 0.5) u

                    else
                        first (free || gap u >= 0) rest

                [] ->
                    0

        narrow n low high =
            let
                mid =
                    (low + high) / 2
            in
            if n == 0 then
                low

            else if gap mid < 0 then
                narrow (n - 1) low mid

            else
                narrow (n - 1) mid high
    in
    first False samples


signed : Pusher -> Float -> Float
signed p u =
    if p.sweep < 0 then
        -u

    else
        u


{-| How far the star has gone in the direction of the push, at part `p` of it;
`from` is the star's angle before the press. It ends at exactly one step.
-}
step : Bool -> Float -> Float -> Float
step ahead from p =
    let
        pusher =
            if ahead then
                plus

            else
                minus

        driven q =
            max 0 ((path q).along * abs pusher.sweep - lost pusher from)
    in
    if p <= 0.55 then
        driven p

    else
        let
            end =
                driven 0.55
        in
        end + (degrees 30 - end) * smooth 0.66 0.9 p


{-| Where the finger is: on its path, or held off by a point of the star
standing at `turned`.
-}
fingerAt : Bool -> Float -> Float -> { angle : Float, radius : Float }
fingerAt ahead turned p =
    let
        pusher =
            if ahead then
                plus

            else
                minus

        meant =
            path p

        angle =
            pusher.finger + meant.along * pusher.sweep

        radius =
            if fingerGap turned angle meant.radius >= -1.0e-6 then
                meant.radius

            else
                Follow.settle { free = outRadius, deep = meant.radius } (fingerGap turned angle)
    in
    { angle = angle, radius = radius }


{-| The lever's turn about its pivot and the finger's slide along it.
-}
carried : Pusher -> { angle : Float, radius : Float } -> { swing : Float, slide : Float }
carried p tip =
    let
        ( long, to ) =
            away p.pivot (polar origin tip.radius tip.angle)

        ( restLong, restTo ) =
            reach p
    in
    { swing = atan2 (sin (to - restTo)) (cos (to - restTo)), slide = long - restLong }


pusherLever : Pusher -> Solid
pusherLever p =
    let
        long =
            Tuple.first (reach p)

        tail =
            List.map (\q -> ( q, 0.3 )) p.tail
    in
    Cut
        (Kit.union
            [ Kit.Lever.lever pusherLevel
                { path = ( onArm p (long - 0.75), 0.24 ) :: ( p.pivot, 0.34 ) :: tail
                , bosses = [ ( p.pivot, 0.55 ) ]
                , holes = []
                }
            ]
        )
        (Kit.drill pusherLevel [ ( p.pivot, 0.28 ) ]
            ++ [ Kit.prism (span 10.3 10.8)
                    { outline = Kit.Lever.bar [ ( onArm p (long - 1.75), 0.09 ), ( onArm p long, 0.09 ) ]
                    , windows = []
                    , holes = []
                    }
               ]
        )


finger : Pusher -> Solid
finger p =
    let
        long =
            Tuple.first (reach p)

        from =
            long - 1.25

        bar =
            Kit.prism pusherLevel
                { outline = Kit.Lever.bar [ ( onArm p from, 0.09 ), ( onArm p (long - 0.05), 0.09 ) ]
                , windows = []
                , holes = []
                }
    in
    Kit.union [ bar, Kit.disc (onArm p long) pusherLevel fingerRadius ]


{-| The pivot screw: a post from the plate with its head over the lever.
-}
pusherPost : Pusher -> Solid
pusherPost p =
    let
        screw from =
            Kit.arbor p.pivot
                [ { radius = 0.45, from = from, to = 10.47 }
                , { radius = 0.28, from = 10.47, to = 10.62 }
                , { radius = 0.45, from = 10.62, to = 10.7 }
                ]

        -- The repeater's pin 82 arm sweeps under the "+" pivot, so that one
        -- stands on a cock from a pillar to the side of the sweep.
        pillar =
            ( -4.3, 6.6 )
    in
    if p.ahead then
        Kit.union
            [ screw 8.92
            , Kit.Lever.lever (span 8.92 9)
                { path = [ ( pillar, 0.3 ), ( p.pivot, 0.45 ) ], bosses = [], holes = [] }
            , post pillar 0.3 9
            ]

    else
        screw 8.1


returnSpring : Pusher -> Solid
returnSpring p =
    Kit.union
        [ Kit.Lever.lever pusherLevel
            { path = [ ( p.foot, 0.07 ), ( springTip p, 0.05 ) ]
            , bosses = [ ( p.foot, 0.25 ) ]
            , holes = []
            }
        , post p.foot 0.2 10.47
        ]


{-| The spring's turn that keeps it on a tail turned by `swing`.
-}
springSwing : Pusher -> Float -> Float
springSwing p =
    pressed
        { pivot = p.pivot
        , arm = List.head p.tail |> Maybe.withDefault p.pivot
        , foot = p.foot
        , tip = springTip p
        }


{-| Where the return spring's wire ends: short of the touch, at the side of the
tail.
-}
springTip : Pusher -> Point
springTip p =
    let
        ( fx, fy ) =
            p.foot

        ( tx, ty ) =
            p.touch

        tail =
            List.head p.tail |> Maybe.withDefault p.pivot

        -- Half widths, and a hair.
        short =
            0.366
                / abs (sin (Tuple.second (away p.foot p.touch) - Tuple.second (away p.pivot tail)))
                / Tuple.first (away p.foot p.touch)
    in
    ( tx + (fx - tx) * short, ty + (fy - ty) * short )


{-| The turn of a spring about its foot that keeps its tip as far from the line
of an arm, as the arm turns by `swing` about its pivot, as it was built.
-}
pressed : { pivot : Point, arm : Point, foot : Point, tip : Point } -> Float -> Float
pressed o swing =
    let
        ( _, built ) =
            away o.pivot o.arm

        ( long, from ) =
            away o.foot o.tip

        -- How far a point is to the left of the arm's line at a bearing.
        aside bearing ( x, y ) =
            cos bearing * (y - Tuple.second o.pivot) - sin bearing * (x - Tuple.first o.pivot)

        lean =
            asin (clamp -1 1 ((aside built o.tip - aside (built + swing) o.foot) / long))

        to =
            built
                + swing
                + (if cos (from - built) >= 0 then
                    lean

                   else
                    pi - lean
                  )
    in
    atan2 (sin (to - from)) (cos (to - from))



-- Day and night


{-| The disc turns half as far as the zone's tube, the other way.
-}
discWheel : Solid
discWheel =
    Cut (Gear.pinion Layout.dayNightGear) (Kit.drill Layout.dayNightGear.z [ ( dayNightAt, 0.25 ) ])


{-| The direction of the window from the disc's arbor.
-}
windowLine : Float
windowLine =
    atan2 (Layout.windows.dayNight.y - Layout.dayNight.y) (Layout.windows.dayNight.x - Layout.dayNight.x)


disc : Part
disc =
    let
        -- At noon the disc has made half a turn: white is painted where the
        -- window then looks.
        white =
            windowLine - pi

        half =
            dayNightAt
                :: List.map (\i -> polar dayNightAt 3.75 (white - pi / 2 + pi * toFloat i / 32)) (List.range 0 32)
    in
    Part.new
        { id = "day-night-disc"
        , name = "Day and night disc"
        , finish = Lacquer 0x001F3A8A
        , evidence = Part.evidence Part.Photo "B51" "blue and white disc on its toothed wheel; radius fits the window"
        }
        (Cut (Kit.disc dayNightAt (span 10.52 10.66) 3.8) [ Kit.disc dayNightAt (span 10.4 10.8) 0.25 ])
        |> Part.printed { face = Print.TimeFace, marks = [ Print.Fill { points = half, ink = 0x00F4F4F0 } ] }


discHub : Solid
discHub =
    Cut (Kit.disc dayNightAt (span 10.5 10.52) 0.7) [ Kit.disc dayNightAt (span 10.4 10.6) 0.25 ]



-- Parts and poses


part : String -> String -> Finish -> Part.Evidence -> Solid -> Part
part id name finish evidence solid =
    Part.new { id = id, name = name, finish = finish, evidence = evidence } solid


pusherParts : Pusher -> List Part
pusherParts p =
    let
        named what =
            what ++ ", second zone " ++ p.name
    in
    [ part (p.id ++ "-lever") (named "Pusher lever") Steel (ours "route from the case to the star") (pusherLever p)
    , part (p.id ++ "-finger") (named "Sliding finger") Steel (ours "") (finger p)
    , part (p.id ++ "-spring") (named "Return spring") Steel (ours "") (returnSpring p)
    , part (p.id ++ "-post") (named "Pivot screw") Steel (ours "") (pusherPost p)
    ]


parts : List Part
parts =
    pusherParts plus
        ++ pusherParts minus
        ++ [ disc
           , part "day-night-hub" "Day and night disc hub" Steel (ours "") discHub
           , part "day-night-gear" "Day and night wheel" Steel (ours "64 teeth, 1:2 from the zone's gear") discWheel
           , part "day-night-post" "Day and night wheel post" Steel (ours "") (post dayNightAt 0.25 10.66)
           , part "zone-jumper" "Second zone jumper" Steel (ours "") jumper |> Part.at (Pose.turn jumperPivot (jumperSwing 0))
           , part "zone-jumper-spring" "Second zone jumper spring" Steel (ours "") jumperSpring
                |> Part.at (Pose.turn springFoot (jumperSpringTurn (jumperSwing 0)))
           , part "zone-tube" "Second zone tube, stars and gear" Steel (Part.evidence Part.Official "M63" "second time zone stepped by the + and - pushers; 12-point star and gear are ours") zoneTube
           , part "hour-wheel" "Hour wheel" Brass (ours "48 teeth") hourWheel |> Part.on Layout.centre.id
           , part "setting-wheel" "Setting wheel" Steel (ours "meshes the minute wheel; the crown turns it") setting
           , part "setting-cock" "Setting wheel cock and stud" Steel (ours "") settingCock
           , part "minute-wheel" "Minute wheel and pinion" Brass (ours "42 and 12 teeth") minute |> Part.on Layout.minute.id
           , part "minute-post" "Minute wheel post" Steel (ours "") (post minuteAt Layout.minute.staff 10.3) |> Part.on Layout.minute.id
           , part "cannon-pinion" "Cannon pinion" Brass (ours "14 teeth, tight on the centre arbor") cannon |> Part.on Layout.centre.id
           ]


{-| The zone tube's turn from the hour wheel's, and how far its star is through
a press.
-}
zoneTurn : State -> Float -> Float
zoneTurn state hour =
    let
        settled hours =
            hour - toFloat hours * degrees 30
    in
    case state.push of
        Nothing ->
            settled state.zoneHours

        Just press ->
            let
                way =
                    if press.ahead then
                        1

                    else
                        -1

                before =
                    settled (state.zoneHours - way)
            in
            before - toFloat way * step press.ahead before (press.elapsed / State.pushSeconds)


{-| The day and night disc, from the hands' seconds of the day: half a turn for
every turn of the zone's tube.
-}
dayNightTurn : State -> Float -> Float
dayNightTurn state shown =
    let
        hour =
            -2 * pi * shown / 43200

        short =
            zoneTurn state hour - (hour - toFloat state.zoneHours * degrees 30)
    in
    2 * pi * shown / 86400 + toFloat state.zoneHours * degrees 15 - short / 2


pusherPoses : Float -> State -> Pusher -> List ( String, Pose )
pusherPoses turned state p =
    let
        ( swing, slide ) =
            case state.push of
                Just press ->
                    if press.ahead == p.ahead then
                        let
                            c =
                                carried p (fingerAt p.ahead turned (press.elapsed / State.pushSeconds))
                        in
                        ( c.swing, c.slide )

                    else
                        ( 0, 0 )

                Nothing ->
                    ( 0, 0 )

        ( _, line ) =
            reach p

        rocked =
            Pose.turn p.pivot swing
    in
    [ ( p.id ++ "-lever", rocked )
    , ( p.id ++ "-finger", Pose.move (slide * cos line) (slide * sin line) 0 |> Pose.andThen rocked )
    , ( p.id ++ "-spring", Pose.turn p.foot (springSwing p swing) )
    ]


{-| `shown` is the beats the hands stand at.
-}
poses : Float -> State -> List ( String, Pose )
poses shown state =
    let
        turn at r =
            Pose.turn at (Gear.turn r shown)

        hour =
            Gear.turn Layout.rate.hour shown

        zone =
            zoneTurn state hour

        swing =
            jumperSwing (zone - hour)

        spring =
            jumperSpringTurn swing - jumperSpringTurn (jumperSwing 0)

        onHour =
            Pose.turn origin hour

        disc_ =
            Pose.turn dayNightAt (dayNightTurn state (shown / 7))

        minuteTurn =
            Gear.turn Layout.rate.minute shown
    in
    [ ( "cannon-pinion", turn origin Layout.rate.centre )
    , ( "minute-wheel", turn minuteAt Layout.rate.minute )
    , ( "setting-wheel", Pose.turn settingAt (-minuteTurn * toFloat Layout.minuteWheel.teeth / toFloat Gear.settingWheel.teeth) )
    , ( "hour-wheel", onHour )
    , ( "zone-jumper", Pose.turn jumperPivot (swing - jumperSwing 0) |> Pose.andThen onHour )
    , ( "zone-jumper-spring", Pose.turn springFoot spring |> Pose.andThen onHour )
    , ( "zone-tube", Pose.turn origin zone )
    , ( "day-night-gear", disc_ )
    , ( "day-night-disc", disc_ )
    , ( "day-night-hub", disc_ )
    ]
        ++ pusherPoses zone state plus
        ++ pusherPoses zone state minus


{-| Where the end of a pusher lever's tail is, with the hands at `shown` beats:
the case's push rod rests on it.
-}
tailEnd : Bool -> Float -> State -> Point
tailEnd ahead shown state =
    let
        p =
            if ahead then
                plus

            else
                minus

        end =
            List.reverse p.tail |> List.head |> Maybe.withDefault p.pivot

        swing =
            case state.push of
                Just press ->
                    if press.ahead == ahead then
                        (carried p (fingerAt ahead (zoneTurn state (Gear.turn Layout.rate.hour shown)) (press.elapsed / State.pushSeconds))).swing

                    else
                        0

                Nothing ->
                    0

        ( px, py ) =
            p.pivot

        ( x, y ) =
            end
    in
    Kit.add p.pivot (Kit.rotate swing ( x - px, y - py ))
