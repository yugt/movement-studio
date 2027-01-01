module Going exposing (fits, parts, pose, studies)

{-| Going barrels, train, escapement, balance, motion work, second zone,
day/night and moon. So far: one barrel, the train to the escape wheel and the
motion work.
-}

import Cad.Solid exposing (Solid(..))
import Kit exposing (span)
import Kit.Wheel as Wheel
import Layout exposing (Arbor, Rate, Wheel)
import Part exposing (Finish(..), Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State)


ours : String -> Part.Evidence
ours =
    Part.inferred


staff : Arbor -> List { radius : Float, from : Float, to : Float } -> Solid
staff a =
    Kit.arbor ( a.x, a.y )


drum : Solid
drum =
    let
        a =
            Layout.goingBarrel

        springs =
            Layout.goingSprings

        centre =
            ( a.x, a.y )
    in
    Cut
        (Kit.union
            [ Wheel.wheel { bore = 0 } Layout.goingDrum
            , Kit.tube centre (span springs.z.low (Layout.goingDrum.z.low + 0.05)) springs.radius (springs.radius - 0.3)
            , Kit.disc centre (span springs.z.low (springs.z.low + 0.2)) (springs.radius - 0.25)
            ]
        )
        (Kit.drill (span springs.z.low Layout.goingDrum.z.high) [ ( centre, a.staff ) ])


barrelArbor : Solid
barrelArbor =
    let
        a =
            Layout.goingBarrel
    in
    staff a [ { radius = a.staff, from = 4.0, to = 7.15 }, { radius = 0.8, from = 7.15, to = 7.7 } ]


{-| Wheels pressed on a staff, as one body.
-}
arbor : Arbor -> List Solid -> List { radius : Float, from : Float, to : Float } -> Solid
arbor a wheels sections =
    Kit.union (staff a sections :: wheels)


crossed : Wheel -> Solid
crossed w =
    Wheel.spoked { bore = 0, spokes = 5, hub = w.arbor.staff + 0.35, arm = 0.35, rim = 0.35 } w


pinion : Wheel -> Solid
pinion =
    Wheel.wheel { bore = 0 }


intermediate : Solid
intermediate =
    let
        a =
            Layout.intermediate
    in
    arbor a
        [ pinion Layout.intermediatePinion, pinion Layout.intermediateWheel ]
        [ { radius = a.staff, from = 6.65, to = 8.3 } ]


centreArbor : Solid
centreArbor =
    let
        a =
            Layout.centre
    in
    arbor a
        [ pinion Layout.centrePinion, crossed Layout.centreWheel ]
        [ { radius = a.staff, from = 6.15, to = 11.75 } ]


{-| A train arbor whose upper pivot runs in a jewel of the plate.
-}
jewelled : Arbor -> Float -> List Solid -> Solid
jewelled a low wheels =
    arbor a wheels [ { radius = a.staff, from = low, to = 7.25 }, { radius = 0.15, from = 7.25, to = 7.6 } ]


third : Solid
third =
    jewelled Layout.third 5.6 [ pinion Layout.thirdPinion, crossed Layout.thirdWheel ]


fourth : Solid
fourth =
    jewelled Layout.fourth 5.5 [ pinion Layout.fourthPinion, crossed Layout.fourthWheel ]


escape : Solid
escape =
    let
        a =
            Layout.escape

        wheel =
            Layout.escapeWheel

        at =
            ( a.x, a.y )
    in
    jewelled a
        5.0
        [ pinion Layout.escapePinion
        , Kit.prism wheel.z
            { outline = Wheel.ratchet at { teeth = Layout.going.escapeTeeth, tip = wheel.radius, root = 0.8 * wheel.radius, turn = 0 }
            , windows = Wheel.windows at { hub = 0.5, outer = 0.65 * wheel.radius, spokes = 4, arm = 0.25, turn = 0 }
            , holes = []
            }
        ]


{-| The cannon pinion with its tube for the minute hand.
-}
cannon : Solid
cannon =
    let
        w =
            Layout.cannonPinion

        tubeSpan =
            span w.z.low 11.7
    in
    Cut (Kit.union [ pinion w, Kit.disc ( 0, 0 ) tubeSpan 0.7 ])
        (Kit.drill tubeSpan [ ( ( 0, 0 ), Layout.centre.staff ) ])


minute : Solid
minute =
    let
        a =
            Layout.minute

        at =
            ( a.x, a.y )

        whole =
            span Layout.minuteWheel.z.low Layout.minutePinion.z.high
    in
    Cut
        (Kit.union
            [ Wheel.spoked { bore = 0, spokes = 4, hub = 0.7, arm = 0.35, rim = 0.4 } Layout.minuteWheel
            , Kit.disc at whole 0.45
            , pinion Layout.minutePinion
            ]
        )
        (Kit.drill whole [ ( at, a.staff ) ])


{-| The hour wheel with its tube for the hour hand.
-}
hourWheel : Solid
hourWheel =
    let
        w =
            Layout.hourWheel

        tubeSpan =
            span w.z.low 11.45
    in
    Cut (Kit.union [ pinion w, Kit.disc ( 0, 0 ) tubeSpan 0.9 ])
        (Kit.drill tubeSpan [ ( ( 0, 0 ), 0.7 ) ])


minutePost : Solid
minutePost =
    let
        a =
            Layout.minute
    in
    staff a [ { radius = a.staff, from = 7.5, to = 10.3 } ]


train : String -> String -> Arbor -> Solid -> Part
train id name a solid =
    Part.new { id = id, name = name, finish = Brass, evidence = ours "Layout: teeth, module and place" } solid
        |> Part.on a.id


parts : List Part
parts =
    [ train "hour-wheel" "Hour wheel" Layout.centre hourWheel
    , train "minute-wheel" "Minute wheel and pinion" Layout.minute minute
    , Part.new { id = "minute-post", name = "Minute wheel post", finish = Steel, evidence = ours "" } minutePost
        |> Part.on Layout.minute.id
    , train "cannon-pinion" "Cannon pinion" Layout.centre cannon
    , train "centre-wheel" "Centre wheel and pinion" Layout.centre centreArbor
    , train "third-wheel" "Third wheel and pinion" Layout.third third
    , train "fourth-wheel" "Fourth wheel and pinion" Layout.fourth fourth
    , train "escape-wheel" "Escape wheel and pinion" Layout.escape escape
    , train "intermediate-wheel" "Intermediate wheel and pinion" Layout.intermediate intermediate
    , Part.new { id = "going-barrel", name = "Going barrel", finish = Gilt, evidence = Part.evidence Part.Photo "P363" "drum of 80 +/- 2 teeth; depths are ours" } drum
        |> Part.on Layout.goingBarrel.id
    , Part.new { id = "going-barrel-arbor", name = "Going barrel arbor", finish = Steel, evidence = ours "" } barrelArbor
        |> Part.on Layout.goingBarrel.id
    ]


turning : List ( String, Arbor, Rate )
turning =
    [ ( "hour-wheel", Layout.centre, Layout.rate.hour )
    , ( "minute-wheel", Layout.minute, Layout.rate.minute )
    , ( "cannon-pinion", Layout.centre, Layout.rate.centre )
    , ( "centre-wheel", Layout.centre, Layout.rate.centre )
    , ( "third-wheel", Layout.third, Layout.rate.third )
    , ( "fourth-wheel", Layout.fourth, Layout.rate.fourth )
    , ( "escape-wheel", Layout.escape, Layout.rate.escape )
    , ( "intermediate-wheel", Layout.intermediate, Layout.rate.intermediate )
    , ( "going-barrel", Layout.goingBarrel, Layout.rate.barrel )
    ]


pose : State -> List ( String, Pose )
pose state =
    List.map
        (\( id, a, r ) -> ( id, Pose.turn ( a.x, a.y ) (Layout.turned r state) ))
        turning


fits : List Fit
fits =
    []


{-| Eight moments across one tooth of every mesh.
-}
studies : List Study
studies =
    let
        pitch ( driver, r ) =
            3600 * toFloat r.hours / toFloat (abs r.turns * driver.teeth)

        across seconds =
            List.map (\i -> State.initial (seconds * toFloat i / 8)) (List.range 1 8)
    in
    [ { name = "train"
      , states =
            List.concatMap (pitch >> across)
                [ ( Layout.goingDrum, Layout.rate.barrel )
                , ( Layout.intermediateWheel, Layout.rate.intermediate )
                , ( Layout.centreWheel, Layout.rate.centre )
                , ( Layout.thirdWheel, Layout.rate.third )
                , ( Layout.fourthWheel, Layout.rate.fourth )
                ]
      }
    , { name = "motion work"
      , states =
            List.concatMap (pitch >> across)
                [ ( Layout.cannonPinion, Layout.rate.centre ), ( Layout.minutePinion, Layout.rate.minute ) ]
      }
    ]
