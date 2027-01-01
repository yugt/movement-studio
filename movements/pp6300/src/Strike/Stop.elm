module Strike.Stop exposing
    ( angle
    , apart
    , axis
    , button
    , buttonBearing
    , cam
    , discAxis
    , discTurn
    , end
    , follow
    , free
    , lever
    , manual
    , onDisc
    , pin35
    , pin82
    , pinRadius
    , plateau
    , ramp
    , roller
    , stopCam
    )

{-| The hour stop rocker 48 of CH 706 080 and everything that moves it: lift 46
on the mode disc, button 86 on the quarter snail meeting ramp 87 at the full
hour, pin 82 under the repeater's manual rocker, and the hour rocker's own pin
passing it on the way home. Each is computed as the contact it is, and the hours
are struck only when the stop they leave is out of the hour rocker's way.

Also the disc the cams are on, and the repeater's levers, which the reading of
a strike needs before anything is posed.

-}

import Kit exposing (Point, polar)
import Kit.Lever
import Layout
import Strike.Follow as Follow
import Strike.Snails as Snails



-- The mode disc and its cams


discAxis : Point
discAxis =
    ( -9, -6 )


{-| The disc turns 45 degrees between detents.
-}
discTurn : Float -> Float
discTurn slide =
    degrees 45 * slide


{-| A cam about the disc's axis: its radius at each bearing of the disc.
-}
cam : (Float -> Float) -> List Point
cam radius =
    List.map (\i -> polar discAxis (radius (toFloat i * 3)) (degrees (toFloat i * 3))) (List.range 0 119)


{-| Degrees from `a` to `b`, between -180 and 180.
-}
apart : Float -> Float -> Float
apart a b =
    let
        d =
            b - a
    in
    d - 360 * toFloat (floor ((d + 180) / 360))


{-| 1 within `half` degrees, falling to 0 over `slope` more.
-}
plateau : Float -> Float -> Float -> Float
plateau half slope off =
    clamp 0 1 ((half + slope - abs off) / slope)


{-| Lift 46: low only before the stop's follower in petite sonnerie.
-}
stopCam : List Point
stopCam =
    cam (\a -> 2.2 - 1.2 * plateau 10 14 (apart (stopBearing - 70) a))


stopBearing : Float
stopBearing =
    110


{-| A follower pressed from `press` radians toward its cam, then lifted until
its pin is clear.
-}
follow : { pivot : Point, pin : Point, radius : Float, inward : Float, press : Float } -> List Point -> Float
follow o outline =
    let
        pressed =
            o.inward * o.press
    in
    pressed
        + Follow.lift
            { pivot = o.pivot, pin = Follow.spin o.pivot pressed o.pin, radius = o.radius, limit = -o.inward * (o.press + 0.35) }
            [ outline ]


onDisc : Float -> List Point -> List Point
onDisc slide =
    List.map (Follow.spin discAxis (discTurn slide))



-- The stop


{-| Pin 35 of the hour rocker, that the petite sonnerie's stop stands against:
1.2 from the rocker's pivot, toward the strike arbor.
-}
pin35 : Point
pin35 =
    let
        f =
            Snails.hourRocker.pivot
    in
    polar f 1.2 (Follow.angleOf f ( Layout.strikeLifter.x, Layout.strikeLifter.y ))


{-| The way the hour rocker's pin starts when the rocker falls.
-}
fallWay : Point
fallWay =
    let
        p =
            pin35

        q =
            Follow.spin Snails.hourRocker.pivot 0.1 p

        d =
            Follow.dist p q
    in
    ( (Tuple.first q - Tuple.first p) / d, (Tuple.second q - Tuple.second p) / d )


along : Float -> Point -> Point
along k p =
    Kit.add p ( k * Tuple.first fallWay, k * Tuple.second fallWay )


{-| The stop's end where it stands against the pin, in petite sonnerie.
-}
engagedEnd : Point
engagedEnd =
    along 0.31 pin35


axis : Point
axis =
    along 3.5 engagedEnd


inward : Float
inward =
    if Follow.dist (Follow.spin axis 0.05 roller) discAxis < Follow.dist roller discAxis then
        1

    else
        -1


{-| The turn from withdrawn, as the rocker is drawn, to engaged.
-}
engaged : Float
engaged =
    inward * 0.18


{-| The end as it stands in grande sonnerie, withdrawn by the cam.
-}
end : Point
end =
    Follow.spin axis -engaged engagedEnd


roller : Point
roller =
    polar discAxis 2.355 (degrees stopBearing)



-- Button 86 and ramp 87


{-| The radius of button 86's circle about the centre.
-}
buttonReach : Float
buttonReach =
    2.3


{-| Where button 86 stands on the full hour.
-}
buttonBearing : Float
buttonBearing =
    degrees 207


button : Point
button =
    polar ( 0, 0 ) buttonReach buttonBearing


buttonRadius : Float
buttonRadius =
    0.12


{-| Ramp 87, as the rocker stands withdrawn: a shoe with a face along the
button's circle and a flank that runs out from each end.
-}
ramp : List Point
ramp =
    let
        face =
            buttonReach + buttonRadius

        at r d =
            polar ( 0, 0 ) r (degrees d)
    in
    [ at (face + 1.3) 182
    , at face 199
    , at face 203
    , at face 207
    , at face 211
    , at (face + 1.3) 228
    ]



-- Pin 82 and the repeater's levers


pinRadius : Float
pinRadius =
    0.15


{-| Pin 82 on the stop's tail, as drawn.
-}
pin82 : Point
pin82 =
    ( -5.8, 6.9 )


lever : { axis : Point, input : Point, end : Point }
lever =
    { axis = ( 7.2, 2.2 ), input = ( 9.2, -0.3 ), end = ( 3.1, 5.5 ) }


leverTurn : Float -> Float
leverTurn press =
    -0.13 * press


manualAxis : Point
manualAxis =
    ( 2.6, 8.7 )


manualTail : Point
manualTail =
    ( 3.36, 5.78 )


{-| The manual rocker as the lever's end drives it, `press` from 0 to 1.
-}
manualTurn : Float -> Float
manualTurn press =
    let
        tip =
            Follow.spin lever.axis (leverTurn press) lever.end

        -- The way that takes the tail off the lever's end.
        away =
            if Follow.dist (Follow.spin manualAxis 0.05 manualTail) lever.end > Follow.dist manualTail lever.end then
                1

            else
                -1
    in
    Follow.lift
        { pivot = manualAxis, pin = manualTail, radius = 0.16, limit = away * 0.5 }
        [ Kit.circle tip 0.16 24
        , List.map (Follow.spin lever.axis (leverTurn press)) (Kit.Lever.bar [ ( lever.axis, 0.4 ), ( lever.end, 0.16 ) ])
        ]


{-| The arm of the manual rocker that ends over pin 82, and the repeater's
lever and rocker turns at `press`. The arm is drawn at rest: pressed right in it
lies on the pin with the stop withdrawn.
-}
manual : { axis : Point, tail : Point, armEnd : Point, turn : Float -> Float, leverTurn : Float -> Float }
manual =
    { axis = manualAxis
    , tail = manualTail
    , armEnd = Follow.spin manualAxis -(manualTurn 1) ( -7.1, 6.98 )
    , turn = manualTurn
    , leverTurn = leverTurn
    }


{-| The arm's lower face with everything it has swept above it, so that a pin
it has passed over counts as under it still.
-}
armSweep : Float -> List Point
armSweep press =
    let
        ( ex, ey ) =
            manual.armEnd

        ( ax, ay ) =
            manualAxis
    in
    List.map (Follow.spin manualAxis (manualTurn press))
        [ ( ex, ey - 0.15 ), ( ax, ay - 0.15 ), ( ax, ay + 3 ), ( ex, ey + 3 ) ]



-- Where the stop stands


{-| The stop's turn from withdrawn: as far engaged as the cam leaves it and
nothing else pushes it out.
-}
angle : { slide : Float, seconds : Float, press : Float, fallen : Float } -> Float
angle o =
    let
        cammed =
            follow { pivot = axis, pin = roller, radius = 0.15, inward = inward, press = 0.18 }
                (onDisc o.slide stopCam)

        -- A thing that stands still pushes the ramp or the end aside.
        cleared pin radius outline =
            cammed
                - Follow.lift
                    { pivot = axis, pin = Follow.spin axis -cammed pin, radius = radius, limit = cammed }
                    [ outline ]

        -- The button, and the arm behind it as far in as the ramp can reach.
        byButton =
            List.map
                (\r ->
                    cleared (Follow.spin ( 0, 0 ) (Snails.snailAngle o.seconds) (polar ( 0, 0 ) r buttonBearing))
                        (buttonRadius + 0.004)
                        ramp
                )
                [ 1.1, 1.3, 1.5, 1.7, 1.9, 2.1, buttonReach ]

        byPin82 =
            if o.press > 0 then
                cammed
                    + Follow.lift
                        { pivot = axis, pin = Follow.spin axis cammed pin82, radius = pinRadius + 0.004, limit = -cammed }
                        [ armSweep o.press ]

            else
                cammed

        -- The hour rocker's pin, on its way home past the end.
        byPin35 =
            if o.fallen > 0 then
                cleared
                    (Follow.spin Snails.hourRocker.pivot (o.fallen * 12 / toFloat Snails.hourRocker.teeth) pin35)
                    0.16
                    (Kit.circle end 0.15 24)

            else
                cammed
    in
    List.foldl
        (\a best ->
            if abs a < abs best then
                a

            else
                best
        )
        cammed
        (byPin82 :: byPin35 :: byButton)


{-| Whether the stop lets the hour rocker fall when a strike is let off.
-}
free : { slide : Float, seconds : Float, press : Float } -> Bool
free o =
    abs (angle { slide = o.slide, seconds = o.seconds, press = o.press, fallen = 0 }) < 0.06
