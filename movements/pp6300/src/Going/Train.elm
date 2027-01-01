module Going.Train exposing (fits, parts, poses)

{-| From the drum to the escape wheel, with the lever. Every arbor turns as far
as the escape wheel has let it.

The centre wheel and its pinion are one sleeve on the centre arbor, held by
friction: in running they drive the arbor, and in setting the hands the arbor
turns under them while the train stands.

-}

import Cad.Solid exposing (Solid(..))
import Going.Escapement as Escapement
import Going.Gear as Gear
import Kit exposing (Point, span)
import Kit.Lever
import Kit.Wheel as Wheel
import Layout exposing (Arbor)
import Part exposing (Finish(..), Fit, Part)
import Pose exposing (Pose)
import State exposing (State)


at : Arbor -> Point
at a =
    ( a.x, a.y )


ours : String -> Part.Evidence
ours =
    Part.inferred


{-| Wheels on a staff, as one body.
-}
arbor : Arbor -> List Solid -> List { radius : Float, from : Float, to : Float } -> Solid
arbor a wheels staff =
    Kit.union (Kit.arbor (at a) staff :: wheels)


{-| A staff that turns in a bridge jewel at z 3.2 and a plate jewel at 7.3, with
0.02 mm of end shake at each.
-}
sections : { pivot : Float, radius : Float } -> List { radius : Float, from : Float, to : Float }
sections o =
    [ { radius = o.pivot, from = 3.3, to = 4.12 }
    , { radius = o.radius, from = 4.12, to = 7.28 }
    , { radius = o.pivot, from = 7.28, to = 7.58 }
    ]


third : Solid
third =
    arbor Gear.third [ Gear.pinion Gear.thirdPinion, Gear.crossed Gear.thirdWheel ] (sections { pivot = 0.15, radius = 0.22 })


fourth : Solid
fourth =
    arbor Layout.fourth [ Gear.pinion Gear.fourthPinion, Gear.crossed Gear.fourthWheel ] (sections { pivot = 0.15, radius = 0.25 })


escape : Solid
escape =
    let
        a =
            Layout.escape

        wheel =
            span 5.15 5.3
    in
    arbor a
        [ Gear.pinion Gear.escapePinion
        , Kit.prism wheel
            { outline = Escapement.escapeOutline
            , windows = Wheel.windows (at a) { hub = 0.45, outer = 0.66 * Escapement.wheelRadius, spokes = 4, arm = 0.2, turn = 0.3 }
            , holes = []
            }
        ]
        (sections { pivot = 0.08, radius = 0.2 })


{-| Lower end of the intermediate arbor in a cock under the third wheel, upper
end in a cock on the time face of the plate.
-}
intermediate : Solid
intermediate =
    arbor Layout.intermediate
        [ Gear.pinion Layout.intermediatePinion, Gear.pinion Layout.intermediateWheel ]
        [ { radius = 0.12, from = 6.08, to = 6.52 }
        , { radius = 0.25, from = 6.52, to = 8.08 }
        , { radius = 0.12, from = 8.08, to = 8.28 }
        ]


{-| Bridge pivot at the calendar end, a thin run past the third wheel, the
friction seat of the sleeve and the seats of cannon pinion and minute hand.
-}
centreArbor : Solid
centreArbor =
    Kit.arbor (at Layout.centre)
        [ { radius = 0.2, from = 2.9, to = 4.12 }
        , { radius = 0.25, from = 4.12, to = 6.28 }
        , { radius = 0.4, from = 6.28, to = 8.1 }
        , { radius = Layout.centre.staff, from = 8.1, to = 11.75 }
        ]


{-| Bored 0.002 mm under the arbor's seat: the friction that drives the hands.
-}
centreWheel : Solid
centreWheel =
    let
        a =
            at Layout.centre
    in
    Cut
        (Kit.union
            [ Gear.crossed Gear.centreWheel
            , Gear.pinion Gear.centrePinion
            , Kit.disc a (span 6.3 8.05) 0.55
            ]
        )
        [ Kit.disc a (span 6 8.3) 0.398 ]



-- Lever


pallet : Point
pallet =
    at Layout.pallet


stoneId : Float -> String
stoneId side =
    if side < 0 then
        "pallet-stone-exit"

    else
        "pallet-stone-entry"


stone : Float -> Solid
stone side =
    Kit.prism (span 5.14 5.31) { outline = List.map Escapement.world (Escapement.stoneOutline side), windows = [], holes = [] }


{-| Fork, horns, the two pallet arms with their slots, and the guard pin a level
below the horns.
-}
lever : Solid
lever =
    let
        level =
            span 5.12 5.32

        arm side =
            let
                s =
                    Escapement.stone side

                end =
                    Kit.add s.lock ( 0.55 * Tuple.first s.axis, 0.55 * Tuple.second s.axis )
            in
            Kit.prism level
                { outline =
                    Kit.Lever.bar
                        [ ( Escapement.world ( 0, 0 ), 0.2 ), ( Escapement.world end, 0.22 ) ]
                , windows = []
                , holes = []
                }

        prism z outline =
            Kit.prism z { outline = List.map Escapement.world outline, windows = [], holes = [] }
    in
    Cut
        (Kit.union
            [ Kit.disc pallet level 0.34
            , prism level Escapement.forkOutline
            , arm -1
            , arm 1
            , prism (span 5.31 5.49) [ ( -2.05, 0.06 ), ( -2.18, 0.06 ), ( -2.18, -0.06 ), ( -2.05, -0.06 ) ]
            , prism (span 5.37 5.49) Escapement.dart
            ]
        )
        [ Kit.disc pallet (span 4.9 5.7) 0.2
        , prism (span 5.1 5.34) (Escapement.stoneOutline -1)
        , prism (span 5.1 5.34) (Escapement.stoneOutline 1)
        ]


palletStaff : Solid
palletStaff =
    Kit.arbor pallet
        [ { radius = 0.07, from = 4.92, to = 5.09 }
        , { radius = 0.2, from = 5.09, to = 7.28 }
        , { radius = 0.08, from = 7.28, to = 7.58 }
        ]


bankingPin : Point -> Solid
bankingPin p =
    Kit.disc p (span 5.15 7.3) 0.077


train : String -> String -> Arbor -> Solid -> Part
train id name a solid =
    Part.new { id = id, name = name, finish = Brass, evidence = ours "teeth, module and place" } solid
        |> Part.on a.id


parts : List Part
parts =
    let
        onPallet id name finish note solid =
            Part.new { id = id, name = name, finish = finish, evidence = ours note } solid
                |> Part.on Layout.pallet.id

        -- Built on the centre line, they rest on the exit bank, where the wheel
        -- at midnight is drawn.
        banked =
            Part.at (Pose.turn pallet restFork)

        jewel side =
            banked (onPallet (stoneId side) (String.replace "pallet-stone-" "Pallet stone, " (stoneId side)) Ruby "stone and draw" (stone side))
    in
    [ train "centre-wheel" "Centre wheel and pinion, friction sleeve" Layout.centre centreWheel
    , Part.new { id = "centre-arbor", name = "Centre arbor", finish = Steel, evidence = ours "" } centreArbor |> Part.on Layout.centre.id
    , train "third-wheel" "Third wheel and pinion" Gear.third third
    , train "fourth-wheel" "Fourth wheel and pinion" Layout.fourth fourth
    , train "intermediate-wheel" "Intermediate wheel and pinion" Layout.intermediate intermediate
    , Part.new { id = "escape-wheel", name = "Escape wheel and pinion", finish = Steel, evidence = ours "20 club teeth" } escape |> Part.on Layout.escape.id
    , banked (onPallet "pallet-fork" "Pallet fork" Steel "Swiss lever" lever)
    , jewel -1
    , jewel 1
    , onPallet "pallet-staff" "Pallet staff" Steel "" palletStaff
    ]
        ++ List.indexedMap (\i p -> onPallet ("banking-pin-" ++ String.fromInt (i + 1)) "Banking pin" Steel "" (bankingPin p)) Escapement.banking


fits : List Fit
fits =
    [ Part.fit "centre-wheel" "centre-arbor" 0.01 "friction fit that drives the hands and lets them be set" ]


restFork : Float
restFork =
    (Escapement.sampleAt 0 -pi).fork


{-| `passed` is the beats the escape wheel has passed.
-}
poses : Float -> State -> List ( String, Pose )
poses passed state =
    let
        sample =
            Escapement.sample state

        turn a r =
            Pose.turn (at a) (Gear.turn r passed)

        rocked =
            Pose.turn pallet (sample.fork - restFork)

        -- The hands' time, which setting moves apart from the train's.
        shown =
            passed + state.setting * toFloat Layout.going.vibrationsPerHour / 3600
    in
    [ ( "centre-wheel", turn Layout.centre Layout.rate.centre )
    , ( "centre-arbor", Pose.turn (at Layout.centre) (Gear.turn Layout.rate.centre shown) )
    , ( "third-wheel", turn Gear.third Layout.rate.third )
    , ( "fourth-wheel", turn Layout.fourth Layout.rate.fourth )
    , ( "intermediate-wheel", turn Layout.intermediate Layout.rate.intermediate )
    , ( "escape-wheel", Pose.turn (at Layout.escape) (Escapement.escapeTurn passed) )
    , ( "pallet-fork", rocked )
    , ( "pallet-stone-exit", rocked )
    , ( "pallet-stone-entry", rocked )
    ]
