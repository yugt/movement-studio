module Assembly exposing (Entry, Flexed, entries, flexed, meshes, moving, parts, pivots, poses, posesByModule, rolling, rolls, wheels)

{-| Joins the modules. `parts` is in removal order: first what comes off the front, from the top down,
then the case, then the back, from the outside in. Within one level a module keeps its own order.
-}

import Astro.Calendar
import Astro.Civil
import Astro.Plates
import Astro.Sun
import Base.Chrono
import Base.Going
import Base.Going.Barrel as Barrel
import Base.Plates
import Base.Stars
import Base.Strike
import Base.Tourbillon
import Dict
import Exterior.Back
import Exterior.Case
import Exterior.Front
import Layout
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)
import Set


type alias Module =
    { name : String, parts : List Part, pose : State -> List ( String, Pose ), pivots : List Pivot, wheels : List Wheel, meshes : List Mesh }


type alias Entry =
    { module_ : String, part : Part }


type Side
    = FromFront
    | FromBack


sections : List ( Side, List Module )
sections =
    [ ( FromFront, [ Module "Exterior.Front" Exterior.Front.parts Exterior.Front.pose Exterior.Front.pivots Exterior.Front.wheels Exterior.Front.meshes ] )
    , ( FromFront
      , [ Module "Astro.Sun" Astro.Sun.parts Astro.Sun.pose Astro.Sun.pivots Astro.Sun.wheels Astro.Sun.meshes
        , Module "Astro.Civil" Astro.Civil.parts Astro.Civil.pose Astro.Civil.pivots Astro.Civil.wheels Astro.Civil.meshes
        , Module "Astro.Calendar" Astro.Calendar.parts Astro.Calendar.pose Astro.Calendar.pivots Astro.Calendar.wheels Astro.Calendar.meshes
        , Module "Astro.Plates" Astro.Plates.parts Astro.Plates.pose Astro.Plates.pivots Astro.Plates.wheels Astro.Plates.meshes
        ]
      )
    , ( FromBack, [ Module "Exterior.Case" Exterior.Case.parts Exterior.Case.pose Exterior.Case.pivots Exterior.Case.wheels Exterior.Case.meshes ] )
    , ( FromBack, [ Module "Exterior.Back" Exterior.Back.parts Exterior.Back.pose Exterior.Back.pivots Exterior.Back.wheels Exterior.Back.meshes ] )
    , ( FromBack
      , [ Module "Base.Chrono" Base.Chrono.parts Base.Chrono.pose Base.Chrono.pivots Base.Chrono.wheels Base.Chrono.meshes
        , Module "Base.Strike" Base.Strike.parts Base.Strike.pose Base.Strike.pivots Base.Strike.wheels Base.Strike.meshes
        , Module "Base.Stars" Base.Stars.parts Base.Stars.pose Base.Stars.pivots Base.Stars.wheels Base.Stars.meshes
        , Module "Base.Tourbillon" Base.Tourbillon.parts Base.Tourbillon.pose Base.Tourbillon.pivots Base.Tourbillon.wheels Base.Tourbillon.meshes
        , Module "Base.Going" Base.Going.parts Base.Going.pose Base.Going.pivots Base.Going.wheels Base.Going.meshes
        , Module "Base.Plates" Base.Plates.parts Base.Plates.pose Base.Plates.pivots Base.Plates.wheels Base.Plates.meshes
        ]
      )
    ]


modules : List Module
modules =
    List.concatMap Tuple.second sections


entries : List Entry
entries =
    let
        ordered ( side, members ) =
            members
                |> List.concatMap (\m -> List.map (Entry m.name) m.parts)
                |> List.sortBy
                    (\e ->
                        case side of
                            FromFront ->
                                -e.part.level

                            FromBack ->
                                e.part.level
                    )
    in
    List.concatMap ordered sections
        |> squeezed


{-| The modules count levels as finely as they like, with gaps. The shared exploded view spreads one step per level,
so the levels in use are ranked and brought to `explodedSteps` steps, in the same order.
-}
squeezed : List Entry -> List Entry
squeezed list =
    let
        used =
            Set.toList (Set.fromList (List.map (.part >> .level) list))

        ranks =
            Dict.fromList (List.indexedMap (\i level -> ( level, i )) used)

        step level =
            round (toFloat (Maybe.withDefault 0 (Dict.get level ranks)) * explodedSteps / toFloat (max 1 (List.length used - 1)))

        fit part =
            { part | level = step part.level }
    in
    List.map (\e -> { e | part = fit e.part }) list


explodedSteps : Float
explodedSteps =
    9


parts : List Part
parts =
    List.map .part entries


pivots : List Pivot
pivots =
    List.concatMap .pivots modules


wheels : List Wheel
wheels =
    List.concatMap .wheels modules


meshes : List Mesh
meshes =
    List.concatMap .meshes modules


posesByModule : State -> List ( String, Pose )
posesByModule state =
    List.concatMap (\m -> m.pose state) modules


{-| Ids of the parts that have a pose, in the order of `poses`.
-}
moving : List String
moving =
    List.map Tuple.first (posesByModule Model.rest)


{-| Parts that turn about the stem (parallel to x at y 0, z `Layout.stemZ`), with their angle. The roll
comes before the part's pose.
-}
turnedByStem : List ( String, State -> Float )
turnedByStem =
    List.map (\id -> ( id, Base.Going.roll )) ([ "case_crown", "case_stem" ] ++ Base.Going.rolling)
        ++ [ ( "winding_pinion", Base.Going.windingRoll ) ]


rolling : List String
rolling =
    List.map Tuple.first turnedByStem


{-| The angle of every rolling part, in the order of `rolling`.
-}
rolls : State -> List Float
rolls state =
    List.map (\( _, angle ) -> angle state) turnedByStem


{-| The two springs that change shape: what shared/renderer's `transferRibbon` and `flex` need.
-}
type alias Flexed =
    { mainspring : { part : String, x : Float, y : Float, reference : Barrel.Pack, current : Barrel.Pack, phase : Float }
    , hairspring : { part : String, x : Float, y : Float, angle : Float, rig : { inner : Float, outer : Float, start : Float, curb : Float, active : Float, sweep : Float, bend : Float, direction : Float } }
    }


flexed : State -> Flexed
flexed state =
    let
        ( x, y ) =
            Layout.barrelAxis

        h =
            Base.Tourbillon.hairspring

        modelled =
            Barrel.springPack 1
    in
    { mainspring = { part = "mainspring", x = x, y = y, reference = modelled, current = Barrel.springPack state.reserve, phase = modelled.phase }
    , hairspring = { part = h.part, x = h.x, y = h.y, angle = h.angle state, rig = h.rig }
    }


{-| angle, x, y, z of every moving part, flat, in the order of `moving`.
-}
poses : State -> List Float
poses state =
    let
        found =
            Dict.fromList (posesByModule state)

        values id =
            let
                p =
                    Dict.get id found |> Maybe.withDefault Model.still
            in
            [ p.angle, p.x, p.y, p.z ]
    in
    List.concatMap values moving
