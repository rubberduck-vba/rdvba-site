Attribute VB_Name = "Messages"
Attribute VB_Description = "The site's message, which every page shows between two dates."
'@Folder("Site")
'@ModuleDescription("The site's message, which every page shows between two dates.")
Option Explicit

Public Const Path As String = "content/message.json"

' The answer of a message's JSON text, at a moment in UTC. It is a Dictionary and not a class, since one of its names, type, is a reserved word.
Public Function AnswerOf(ByVal text As String, ByVal moment As Date) As Object
    Dim answer As Object
    Set answer = JsonValue.Deserialize(text)

    ' RDCore 0.5.5 can't fill an object of a class of a project that another one references, as the tests reference this one: the dates are read here.
    Dim activation As Date
    activation = Dates.FromText(answer.Item("activation"))
    Dim expiration As Date
    expiration = Dates.FromText(answer.Item("expiration"))

    answer.Item("activation") = Dates.Utc(activation)
    answer.Item("expiration") = Dates.Utc(expiration)
    answer.Item("show") = IsShown(activation, expiration, moment)
    Set AnswerOf = answer
End Function

' The message shows from its activation, and no longer at its expiration.
Public Function IsShown(ByVal activation As Date, ByVal expiration As Date, ByVal moment As Date) As Boolean
    IsShown = activation <= moment And moment < expiration
End Function
