module Strike.Shape exposing
    ( Span
    , arcPoints
    , centre
    , part
    , patent
    , post
    , prism
    , strip
    , z
    )

{-| Small things the strikework modules share.
-}

import Cad.Solid exposing (Solid)
import Kit exposing (Point, polar)
import Kit.Lever
import Layout
import Part exposing (Class(..), Finish(..), Part)


z : Float -> Float -> Span
z =
    Kit.span


{-| The axis of the strike arbor.
-}
centre : Point
centre =
    ( Layout.strikeLifter.x, Layout.strikeLifter.y )


type alias Span =
    Layout.Span


prism : Span -> List Point -> List ( Point, Float ) -> Solid
prism span outline holes =
    Kit.prism span { outline = outline, windows = [], holes = holes }


strip : Span -> List ( Point, Float ) -> Solid
strip span path =
    Kit.Lever.lever span { path = path, bosses = [], holes = [] }


arcPoints : Point -> Float -> Float -> Float -> Int -> List Point
arcPoints c r from to n =
    List.map (\i -> polar c r (from + (to - from) * toFloat i / toFloat n)) (List.range 0 n)


{-| A post standing on the plate.
-}
post : Point -> Span -> Float -> Solid
post at span radius =
    Kit.disc at span radius


patent : String -> Part.Evidence
patent =
    Part.evidence Patent "CH706"


part : String -> String -> Finish -> Part.Evidence -> Solid -> Part
part id name finish evidence solid =
    Part.new { id = id, name = name, finish = finish, evidence = evidence } solid
