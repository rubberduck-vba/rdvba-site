VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SiteMessages"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The site's message, which every page shows between two dates."
'@Folder("Site.Services")
'@ModuleDescription("The site's message, which every page shows between two dates.")
'@PredeclaredId
'@Exposed
Option Explicit

Implements IMessages

Private Const Path As String = "content/message.json"

Private mStore As IContentStore
Private mClock As IClock

Public Function Create(ByVal store As IContentStore, ByVal clock As IClock) As IMessages
    Dim made As SiteMessages
    Set made = New SiteMessages
    made.Inject store, clock
    Set Create = made
End Function

Friend Sub Inject(ByVal store As IContentStore, ByVal clock As IClock)
    Set mStore = store
    Set mClock = clock
End Sub

' A Dictionary and not a class, since one of the message's names, type, is a reserved word.
Private Function IMessages_Current() As Object
    Dim message As Object
    Set message = JsonValue.Deserialize(mStore.TextOf(Path))

    Dim activation As Date
    activation = Dates.FromText(message.Item("activation"))
    Dim expiration As Date
    expiration = Dates.FromText(message.Item("expiration"))

    Dim moment As Date
    moment = mClock.UtcNow

    message.Item("activation") = Dates.Utc(activation)
    message.Item("expiration") = Dates.Utc(expiration)

    ' The message shows from its activation, and no longer at its expiration.
    message.Item("show") = activation <= moment And moment < expiration
    Set IMessages_Current = message
End Function
