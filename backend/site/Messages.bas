Attribute VB_Name = "Messages"
Attribute VB_Description = "The site's message, which every page shows between two dates."
'@Folder("Site")
'@ModuleDescription("The site's message, which every page shows between two dates.")
Option Explicit

Public Const Path As String = "content/message.json"

' The answer of a message's JSON text, at a moment in UTC. It is a Dictionary and not a class, since one of its names, type, is a reserved word.
Public Function AnswerOf(ByVal text As String, ByVal moment As Date) As Object
    Dim window As MessageWindow
    Set window = JsonValue.Deserialize(text, New MessageWindow)

    Dim answer As Object
    Set answer = JsonValue.Deserialize(text)
    answer.Item("activation") = Dates.Utc(window.activation)
    answer.Item("expiration") = Dates.Utc(window.expiration)
    answer.Item("show") = IsShown(window.activation, window.expiration, moment)
    Set AnswerOf = answer
End Function

' The message shows from its activation, and no longer at its expiration.
Public Function IsShown(ByVal activation As Date, ByVal expiration As Date, ByVal moment As Date) As Boolean
    IsShown = activation <= moment And moment < expiration
End Function
