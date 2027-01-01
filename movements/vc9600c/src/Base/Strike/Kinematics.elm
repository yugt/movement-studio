module Base.Strike.Kinematics exposing
    ( Blow
    , Kind(..)
    , Motion
    , Request
    , Tooth
    , blows
    , duration
    , flange
    , hammerSwing
    , hourTeeth
    , leverRatio
    , minuteTeeth
    , motion
    , palletFold
    , profile
    , quarterTeeth
    , rackRatioMinute
    , rackRatioQuarter
    , rootRadius
    , slot
    , tipRadius
    , trainRatio
    , wheelTeeth
    )

{-| What the shaft, the pieces and the hammers do during a strike. Angles are degrees, positive in the
direction of the fall (clockwise from the front). See docs/STRIKE.md.
-}

import Model exposing (Strike)


type alias Request a =
    { a | hours : Int, quarters : Int, minutes : Int, full : Bool }


type Kind
    = Hour
    | Quarter
    | Minute


type alias Blow =
    { time : Float, hammer : Int, kind : Kind }


{-| Shaft speed set by the governor, degrees a second (inferred).
-}
speed : Float
speed =
    15


{-| Seconds: slide in, racks fall, spring takes over.
-}
pushed : Float
pushed =
    0.5


fallen : Float
fallen =
    0.65


released : Float
released =
    1


flight : Float
flight =
    0.04


{-| Flange lift, slot pitches and where the first hour tooth sits. All inferred.
-}
flange : Float
flange =
    12


hourPitch : Float
hourPitch =
    10


quarterPitch : Float
quarterPitch =
    7


minutePitch : Float
minutePitch =
    6


hourStart : Float
hourStart =
    110


hourOver : Float
hourOver =
    3


pieceOver : Float
pieceOver =
    2


{-| Lever degrees per shaft degree: pinion 18, rack of 147.
-}
leverRatio : Float
leverRatio =
    18 / 147


rackRatioQuarter : Float
rackRatioQuarter =
    24 / 172


rackRatioMinute : Float
rackRatioMinute =
    24 / 144


{-| Governor turns per turn of the shaft.
-}
trainRatio : Float
trainRatio =
    84 / 8 * 48 / 7 * 42 / 6


wheelTeeth : { barrel : Int, pinion1 : Int, wheel1 : Int, pinion2 : Int, wheel2 : Int, pinion3 : Int }
wheelTeeth =
    { barrel = 84, pinion1 = 8, wheel1 = 48, pinion2 = 7, wheel2 = 42, pinion3 = 6 }



-- Teeth


tipRadius : Float
tipRadius =
    3.2


rootRadius : Float
rootRadius =
    2.36


{-| A tooth lifts its hammer on the way back and lets go when its piece stands at `release`.
`width` is the ramp in degrees.
-}
type alias Tooth =
    { release : Float, width : Float }


tooth : Float -> Float -> Int -> Tooth
tooth start pitch k =
    { release = start + (toFloat k - 0.5) * pitch, width = 0.7 * pitch }


{-| Westminster: the hammer of each of the 12 slots, 1 the highest. The three-quarter strike plays slots 12
down to 1 as changes 4, 5 and 1; shorter strikes are its tail.
-}
slot : Int -> Int
slot k =
    List.drop (k - 1) [ 4, 3, 2, 1, 3, 1, 2, 4, 4, 2, 3, 1 ] |> List.head |> Maybe.withDefault 0


hourTeeth : List Tooth
hourTeeth =
    List.map (tooth hourStart hourPitch) (List.range 1 12)


quarterTeeth : Int -> List Tooth
quarterTeeth hammer =
    List.range 1 12 |> List.filter (\k -> slot k == hammer) |> List.map (tooth flange quarterPitch)


minuteTeeth : List Tooth
minuteTeeth =
    List.map (tooth flange minutePitch) (List.range 1 14)


{-| Radius of a toothed piece `offset` degrees behind a tooth's release angle. The tooth's cliff stands
`cliff` degrees on, so that it has just cleared the pallet's nib at the release; from there the flank runs
straight down to the root.
-}
profile : Float -> Tooth -> Float -> Float
profile cliff t offset =
    if offset < cliff || offset > t.width then
        rootRadius

    else
        tipRadius
            * rootRadius
            * sin (degrees (t.width - cliff))
            / (tipRadius * sin (degrees (offset - cliff)) + rootRadius * sin (degrees (t.width - offset)))



-- Falls


hourFall : Request a -> Float
hourFall r =
    hourStart + toFloat r.hours * hourPitch + hourOver


quarterFall : Request a -> Float
quarterFall r =
    if r.full then
        flange + 4 * toFloat r.quarters * quarterPitch + pieceOver

    else
        0


minuteFall : Request a -> Float
minuteFall r =
    if r.full then
        flange + toFloat r.minutes * minutePitch + pieceOver

    else
        0


{-| How far the minute piece stays behind the quarter piece once the hook has dropped.
-}
hooked : Request a -> Float
hooked r =
    if r.full then
        toFloat r.minutes * minutePitch

    else
        0


{-| When the shaft stops: past home by the minutes, so that the minute piece gets home.
-}
turned : Request a -> Float
turned r =
    released + (hourFall r + hooked r) / speed


duration : Request a -> Float
duration r =
    turned r
        + (if r.full then
            0.3

           else
            0
          )


smooth : Float -> Float
smooth x =
    let
        t =
            clamp 0 1 x
    in
    t * t * (3 - 2 * t)


{-| `shaft`, `quarter` and `minute` piece; `unwound` is what the spring has given back since the release.
-}
type alias Motion =
    { shaft : Float, quarter : Float, minute : Float, unwound : Float }


motion : Maybe Strike -> Motion
motion strike =
    case strike of
        Nothing ->
            Motion 0 0 0 0

        Just r ->
            let
                s =
                    r.seconds

                end =
                    turned r

                shaft =
                    if s < pushed then
                        smooth (s / pushed) * hourFall r

                    else if s < released then
                        hourFall r

                    else if s < end then
                        hourFall r - speed * (s - released)

                    else
                        -(hooked r) * (1 - smooth ((s - end) / 0.3))

                falling =
                    smooth ((s - pushed) / (fallen - pushed))

                quarter =
                    if not r.full || s < pushed then
                        0

                    else if s < released then
                        falling * quarterFall r

                    else
                        min (quarterFall r) shaft

                minute =
                    if not r.full || s < pushed || s >= end then
                        0

                    else if s < released then
                        falling * minuteFall r

                    else
                        min (minuteFall r) (shaft + hooked r)
            in
            { shaft = shaft
            , quarter = quarter
            , minute = minute
            , unwound = clamp 0 (hourFall r + hooked r) (speed * (s - released))
            }


{-| Seconds at which each tooth that passes its pallet lets go.
-}
releases : Request a -> Int -> List ( Float, Kind, Tooth )
releases r hammer =
    let
        -- `behind` is how far this piece trails the shaft angle it moves with.
        passing kind fall behind teeth =
            teeth
                |> List.filter (\t -> t.release < fall)
                |> List.map (\t -> ( released + (hourFall r - (t.release - behind)) / speed, kind, t ))
    in
    (if hammer == 4 then
        passing Hour (hourFall r) 0 hourTeeth

     else
        []
    )
        ++ passing Quarter (quarterFall r) 0 (quarterTeeth hammer)
        ++ (if hammer == 1 then
                passing Minute (minuteFall r) (hooked r) minuteTeeth

            else
                []
           )


{-| Every blow of a strike, in order. `time` is when the hammer meets its gong.
-}
blows : Request a -> List Blow
blows r =
    List.range 1 4
        |> List.concatMap (\h -> List.map (\( t, kind, _ ) -> Blow (t + flight) h kind) (releases r h))
        |> List.sortBy .time


{-| Position of a hammer: 1 as the pallet leaves a tooth, 0 at rest on its stop, `-overshoot` on the gong.
`need` is the position at which the pallet rides on a tooth whose piece stands at an angle.
-}
hammerSwing : (Tooth -> Float -> Float) -> Float -> Int -> Maybe Strike -> Float
hammerSwing need overshoot hammer strike =
    case strike of
        Nothing ->
            0

        Just r ->
            let
                m =
                    motion strike

                flying =
                    releases r hammer
                        |> List.map (\( t, _, tooth_ ) -> ( r.seconds - t, tooth_ ))
                        |> List.filter (\( dt, _ ) -> dt >= 0 && dt < 3 * flight)
                        |> List.head

                ridden teeth angle =
                    List.map (\t -> need t angle) teeth |> List.maximum |> Maybe.withDefault 0

                -- Before the spring takes over, the raised hammers hold the pallets clear of the teeth while
                -- they fold back, then lower them between two teeth.
                riding =
                    if r.seconds < released then
                        min (smooth ((r.seconds - fallen) / 0.1)) (smooth ((released - r.seconds) / 0.1))

                    else
                        List.maximum
                            [ if hammer == 4 then
                                ridden hourTeeth m.shaft

                              else
                                0
                            , ridden (quarterTeeth hammer) m.quarter
                            , if hammer == 1 then
                                ridden minuteTeeth m.minute

                              else
                                0
                            ]
                            |> Maybe.withDefault 0
            in
            case flying of
                Just ( dt, tooth_ ) ->
                    let
                        thrown =
                            if dt < flight then
                                let
                                    from =
                                        need tooth_ (tooth_.release + 0.02)
                                in
                                from - (from + overshoot) * (dt / flight)

                            else
                                -overshoot * (1 - smooth ((dt - flight) / (2 * flight)))
                    in
                    if riding > 0 then
                        max thrown riding

                    else
                        thrown

                Nothing ->
                    riding


{-| 1 while the pallets are folded aside to let the falling teeth by.
-}
palletFold : Maybe Strike -> Float
palletFold strike =
    case strike of
        Nothing ->
            0

        Just r ->
            min (smooth (r.seconds / 0.08)) (smooth ((released - 0.1 - r.seconds) / 0.15))
