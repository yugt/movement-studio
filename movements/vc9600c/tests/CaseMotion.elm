port module CaseMotion exposing (main)

{-| The case's solids and its poses over the full travel of every control, for case-motion.test.mjs.
-}

import Base.Strike.Kinematics as Strike
import Cad.Solid
import Drive
import Exterior.Case as Case
import Json.Encode as E
import Model exposing (State)


port caseOutput : E.Value -> Cmd msg


rest : State
rest =
    Model.rest


steps : Int -> List Float
steps n =
    List.map (\i -> toFloat i / toFloat n) (List.range 0 n)


{-| A whole strike of 12:59, the longest travel of the slide and back.
-}
strike : List State
strike =
    let
        struck =
            Drive.struck { rest | civil = (12 * 60 + 59) / 1440 }

        duration =
            Maybe.map Strike.duration struck.strike |> Maybe.withDefault 0

        at seconds =
            { struck | strike = Maybe.map (\k -> { k | seconds = seconds }) struck.strike }
    in
    List.map at (steps 20 ++ List.map (toFloat >> (+) 1) (List.range 0 (floor duration)))


press : (State -> State) -> List State
press button =
    List.map (\t -> Drive.advance (0.4 * t) 0 (button rest)) (steps 8)


samples : List State
samples =
    strike
        ++ press Drive.chronoPush
        ++ press Drive.chronoSplit
        ++ List.map (\c -> { rest | crown = c }) [ 0, 1, 2 ]
        ++ [ { rest | hoursOnly = True } ]
        ++ List.map (\t -> { rest | zone = rest.zone + t }) (steps 10)


part : { a | id : String, solid : Cad.Solid.Solid } -> E.Value
part p =
    E.object [ ( "id", E.string p.id ), ( "solid", Cad.Solid.encodeSolid p.solid ) ]


poses : State -> E.Value
poses s =
    E.object (List.map (\( id, p ) -> ( id, E.list E.float [ p.angle, p.x, p.y, p.z ] )) (Case.pose s))


main : Program () () Never
main =
    Platform.worker
        { init = \_ -> ( (), caseOutput (E.object [ ( "parts", E.list part Case.parts ), ( "samples", E.list poses samples ) ]) )
        , update = \msg _ -> never msg
        , subscriptions = \_ -> Sub.none
        }
