module Part exposing
    ( Class(..)
    , Evidence
    , Finish(..)
    , Fit
    , Part
    , Study
    , at
    , className
    , encode
    , evidence
    , finishName
    , fit
    , inferred
    , level
    , new
    , note
    , on
    , printed
    , step
    )

{-| What a module hands to the page and to the checks.
-}

import Cad.Solid as Solid exposing (Solid)
import Json.Encode as E
import Kit.Print exposing (Print)
import Pose exposing (Pose)
import State exposing (State)


type Class
    = Official
    | Photo
    | Patent
    | Report
    | Inferred


{-| `source` is a key of CREDITS.md, empty for a design of our own.
-}
type alias Evidence =
    { class : Class, source : String, note : String }


type Finish
    = Brass
    | Gilt
    | Steel
    | Blued
    | Nickel
    | Gold
    | Ruby
    | Sapphire
    | Lacquer Int


type alias Part =
    { id : String
    , name : String
    , solid : Solid -- in the part's own frame
    , at : Pose -- where it rests; parts with equal solids share one mesh
    , finish : Finish
    , evidence : Evidence
    , axis : String -- the Layout arbor or pivot it belongs to, or ""
    , step : String -- neighbours with one non-empty step come off together
    , level : Maybe Int -- exploded level; by default from its height
    , group : String -- layer name; by default the module's
    , print : List Print
    }


{-| A part that may share volume with another, and why. `volume` is the most
the two may share, in mm³.
-}
type alias Fit =
    { a : String, b : String, volume : Float, reason : String }


{-| States that cover a travel; the checks pose every part at each one.
-}
type alias Study =
    { name : String, states : List State }


evidence : Class -> String -> String -> Evidence
evidence =
    Evidence


inferred : String -> Evidence
inferred =
    Evidence Inferred ""


new : { id : String, name : String, finish : Finish, evidence : Evidence } -> Solid -> Part
new o solid =
    { id = o.id
    , name = o.name
    , solid = solid
    , at = Pose.still
    , finish = o.finish
    , evidence = o.evidence
    , axis = ""
    , step = ""
    , level = Nothing
    , group = ""
    , print = []
    }


fit : String -> String -> Float -> String -> Fit
fit =
    Fit


at : Pose -> Part -> Part
at pose part =
    { part | at = pose }


on : String -> Part -> Part
on axis part =
    { part | axis = axis }


step : String -> Part -> Part
step key part =
    { part | step = key }


level : Int -> Part -> Part
level n part =
    { part | level = Just n }


note : String -> Evidence -> Evidence
note text e =
    { e | note = text }


printed : Print -> Part -> Part
printed print part =
    { part | print = part.print ++ [ print ] }


className : Class -> String
className class =
    case class of
        Official ->
            "official"

        Photo ->
            "photo"

        Patent ->
            "patent"

        Report ->
            "report"

        Inferred ->
            "inferred"


finishName : Finish -> ( String, Int )
finishName finish =
    case finish of
        Brass ->
            ( "metal", 0x00C9A35C )

        Gilt ->
            ( "metal", 0x00E0B15A )

        Steel ->
            ( "metal", 0x00B9C0C8 )

        Blued ->
            ( "metal", 0x002F4F8F )

        Nickel ->
            ( "metal", 0x00D3D2CC )

        Gold ->
            ( "metal", 0x00E8C878 )

        Ruby ->
            ( "bearing", 0x00BD315A )

        Sapphire ->
            ( "glass", 0x00DDEEFF )

        Lacquer color ->
            ( "matte", color )


{-| Everything but the solid.
-}
encode : Part -> List ( String, E.Value )
encode part =
    let
        ( surface, color ) =
            finishName part.finish
    in
    [ ( "id", E.string part.id )
    , ( "name", E.string part.name )
    , ( "at", Pose.encode part.at )
    , ( "surface", E.string surface )
    , ( "color", E.int color )
    , ( "evidence", E.object [ ( "class", E.string (className part.evidence.class) ), ( "source", E.string part.evidence.source ), ( "note", E.string part.evidence.note ) ] )
    , ( "axis", E.string part.axis )
    , ( "step", E.string part.step )
    , ( "level", Maybe.withDefault E.null (Maybe.map E.int part.level) )
    , ( "group", E.string part.group )
    , ( "print", E.list Kit.Print.encode part.print )
    ]
