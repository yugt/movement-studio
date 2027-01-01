module Going.Escapement exposing
    ( amplitude
    , axis
    , banking
    , beats
    , dart
    , escapeOutline
    , escapeTurn
    , forkOutline
    , lift
    , linkage
    , pin
    , released
    , rollerRadius
    , sample
    , sampleAt
    , stone
    , stoneOutline
    , toothOutline
    , travel
    , wheelAngle
    , wheelRadius
    , world
    )

{-| The Swiss lever with a 20-tooth wheel, as plane geometry.

The timing of lock, impulse and drop is that of `Watch.Lever`. The two pallet
stones are placed from three construction points each: the tooth's corner on the
locking face, the end of impulse and the direction of draw. The wheel's travel
is then solved from the stone faces and the club tooth, so that a tooth is on a
stone at every instant but the drop. Distances and angles are ours.

The pallet frame has the pallet arbor at the origin, the escape wheel along +x
and the balance along -x.

-}

import Kit exposing (Point, polar, rotate)
import Layout
import State exposing (State)
import Watch.Lever as Lever


distance : Layout.Arbor -> Layout.Arbor -> Float
distance a b =
    sqrt ((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)


{-| The direction of the line of centres, from pallet to escape wheel.
-}
axis : Float
axis =
    atan2 (Layout.escape.y - Layout.pallet.y) (Layout.escape.x - Layout.pallet.x)


world : Point -> Point
world =
    rotate axis >> Kit.add ( Layout.pallet.x, Layout.pallet.y )


spacing : Float
spacing =
    distance Layout.escape Layout.pallet


{-| Half the angle the pallets span at the wheel: 4.5 of its teeth.
-}
half : Float
half =
    degrees 40.5


wheelRadius : Float
wheelRadius =
    spacing * cos half


beat : Float
beat =
    pi / toFloat Layout.going.escapeTeeth


drop : Float
drop =
    degrees 1.6


impulse : Float
impulse =
    beat - drop


recoil : Float
recoil =
    degrees 0.25


bank : Float
bank =
    degrees 5


lift : Float
lift =
    degrees 48


{-| Where the corner that locks and the corner that leaves last stand on the
tooth at angle 0. The wheel turns counter-clockwise.
-}
leading : Point
leading =
    polar ( 0, 0 ) (0.975 * wheelRadius) (degrees 3)


heel : Point
heel =
    ( wheelRadius, 0 )


toothOutline : List Point
toothOutline =
    let
        p r a =
            polar ( 0, 0 ) (r * wheelRadius) (degrees a)
    in
    [ heel, leading, p 0.9 1.8, p 0.79 1.2, p 0.77 6, p 0.77 13, p 0.86 15.6, p 0.95 17, p 0.986 17.8 ]


{-| Side -1 is the exit pallet, side 1 the entry pallet.
-}
rest : Float -> Float
rest side =
    pi - side * half


forkAngle : Float -> Float -> Float
forkAngle side stroke =
    side * bank * (2 * stroke - 1)


centre : Point
centre =
    ( spacing, 0 )


type alias Stone =
    { lock : Point, discharge : Point, axis : Point, width : Float }


stone : Float -> Stone
stone side =
    let
        at u turned corner =
            rotate -(forkAngle side u) (Kit.add centre (rotate (rest side + turned) corner))

        lock =
            at 0.14 -recoil leading

        discharge =
            at 0.94 impulse heel

        ( rx, ry ) =
            at 0 0 leading

        ( lx, ly ) =
            lock

        long =
            sqrt ((rx - lx) ^ 2 + (ry - ly) ^ 2)

        ( ax, ay ) =
            ( (rx - lx) / long, (ry - ly) / long )

        ( dx, dy ) =
            ( Tuple.first discharge - lx, Tuple.second discharge - ly )
    in
    Stone lock discharge ( ax, ay ) (abs (ax * dy - ay * dx))


{-| The jewel in the pallet frame, from its working corner back into the arm.
-}
stoneOutline : Float -> List Point
stoneOutline side =
    let
        s =
            stone side

        length =
            0.55

        back =
            Kit.add s.lock (Tuple.mapBoth ((*) length) ((*) length) s.axis)

        ( nx, ny ) =
            ( -(Tuple.second s.axis), Tuple.first s.axis )

        ( dx, dy ) =
            ( Tuple.first s.discharge - Tuple.first s.lock, Tuple.second s.discharge - Tuple.second s.lock )

        across =
            if dx * nx + dy * ny < 0 then
                -s.width

            else
                s.width
    in
    [ s.discharge, s.lock, back, Kit.add back ( across * nx, across * ny ) ]



-- Contact


sub : Point -> Point -> Point
sub ( ax, ay ) ( bx, by ) =
    ( ax - bx, ay - by )


norm : Point -> Float
norm ( x, y ) =
    sqrt (x * x + y * y)


angle : Point -> Float
angle ( x, y ) =
    atan2 y x


{-| Where the line from `a` towards `b` crosses a circle, as fractions of the
way from `a` to `b`.
-}
crossings : Float -> Point -> Point -> Point -> List Float
crossings radius middle a b =
    let
        ( dx, dy ) =
            sub b a

        ( fx, fy ) =
            sub a middle

        qa =
            dx * dx + dy * dy

        qb =
            2 * (fx * dx + fy * dy)

        root =
            sqrt (max 0 (qb * qb - 4 * qa * (fx * fx + fy * fy - radius * radius)))
    in
    [ (-qb - root) / (2 * qa), (-qb + root) / (2 * qa) ]


along : Point -> Point -> Float -> Point
along ( ax, ay ) ( bx, by ) t =
    ( ax + t * (bx - ax), ay + t * (by - ay) )


pick : List Float -> Float
pick list =
    List.sortBy (\t -> abs (t - 0.5)) list |> List.head |> Maybe.withDefault 0


{-| How far the wheel has turned when the stone of `side` is at `stroke`,
before the drop.
-}
engaged : Float -> Float -> Float
engaged side stroke =
    let
        s =
            stone side

        f =
            forkAngle side stroke

        lock =
            rotate f s.lock

        discharge =
            rotate f s.discharge

        turned point corner =
            let
                d =
                    angle (sub point centre) - rest side - angle corner
            in
            atan2 (sin d) (cos d)

        reach =
            norm (sub discharge centre)
    in
    if stroke < 0.14 then
        let
            face =
                Kit.add lock (rotate f s.axis)

            t =
                crossings (norm leading) centre lock face
                    |> List.sortBy abs
                    |> List.head
                    |> Maybe.withDefault 0
        in
        turned (along lock face t) leading

    else if reach >= norm leading then
        -- The stone's corner rides the tooth's impulse face.
        turned discharge (along leading heel (pick (crossings reach ( 0, 0 ) leading heel)))

    else
        -- The tooth's corner rides the stone's impulse face.
        turned (along lock discharge (pick (crossings (norm leading) centre lock discharge))) leading


{-| The wheel's advance within a beat, through the drop to the next lock.
-}
travel : Float -> Float -> Float
travel side stroke =
    if stroke <= 0 then
        engaged side 0

    else if stroke < 0.94 then
        engaged side stroke

    else
        let
            t =
                clamp 0 1 ((stroke - 0.94) / 0.06)
        in
        impulse + drop * (0.45 * t + 0.55 * t * t)



-- Timing


rollerRadius : Float
rollerRadius =
    Lever.rollerRadius linkage


linkage : Lever.Linkage
linkage =
    { distance = distance Layout.balance Layout.pallet
    , lift = lift
    , reference = 0

    -- `Watch.Lever` counts a beat as twelve units.
    , advance = \side stroke -> 12 * travel side stroke / beat
    }


{-| Beats the watch's own train has run since midnight. Setting the hands moves
the centre arbor but not the train.
-}
beats : State -> Float
beats state =
    (State.secondsOfDay state - state.setting) * toFloat Layout.going.vibrationsPerHour / 3600


amplitude : State -> Float
amplitude state =
    degrees (220 + 65 * clamp 0 1 state.reserve.going)


sample : State -> Lever.Sample
sample state =
    Lever.sample linkage (amplitude state) (beats state)


sampleAt : Int -> Float -> Lever.Sample
sampleAt =
    Lever.atAngle linkage


{-| Beats the wheel has passed: the train moves as the escape wheel lets it.
-}
released : State -> Float
released state =
    (sample state).release


escapeTurn : Float -> Float
escapeTurn passed =
    let
        turns =
            passed / toFloat (2 * Layout.going.escapeTeeth)
    in
    2 * pi * (turns - toFloat (floor turns))


{-| The angle in the plane of tooth 0, `passed` beats after midnight.
-}
wheelAngle : Float -> Float
wheelAngle passed =
    axis + rest -1 + escapeTurn passed


{-| The whole wheel at rest, in place.
-}
escapeOutline : List Point
escapeOutline =
    List.range 0 (Layout.going.escapeTeeth - 1)
        |> List.concatMap
            (\i ->
                List.map (rotate (wheelAngle 0 + 2 * beat * toFloat i) >> Kit.add ( Layout.escape.x, Layout.escape.y )) toothOutline
            )



-- The fork and its guard, in the pallet frame


forkOutline : List Point
forkOutline =
    let
        upper =
            [ ( -1.7, 0.12 ), ( -2.05, 0.14 ), ( -2.22, 0.3 ), ( -2.47, 0.32 ), ( -2.5, 0.29 ), ( -2.43, 0.22 ), ( -2.37, 0.15 ), ( -2.3, 0.076 ), ( -2.2, 0.076 ) ]
    in
    (( 0, 0.14 ) :: upper)
        ++ List.reverse (List.map (\( x, y ) -> ( x, -y )) upper)
        ++ [ ( 0, -0.14 ) ]


{-| The guard pin, a level below the horns.
-}
dart : List Point
dart =
    [ ( -2.08, 0.035 ), ( -2.41, 0.035 ), ( -2.46, 0 ), ( -2.41, -0.035 ), ( -2.08, -0.035 ) ]


pin : Float
pin =
    0.07


{-| Banking pins that the fork meets at the ends of its 10 degrees.
-}
banking : List Point
banking =
    let
        x =
            1.5

        y =
            (0.122 + 0.077 + x * sin bank) / cos bank
    in
    [ world ( -x, y ), world ( -x, -y ) ]
