VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SqlMessages"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The site's message, from the database."
'@Folder("Site.Services")
'@ModuleDescription("The site's message, from the database.")
'@PredeclaredId
'@Exposed
Option Explicit

Implements IMessages

' The view has the messages that show now, by the database's clock. Of two, the latest to start wins, then the first by its key.
Private Const SqlCurrent As String = _
    "SELECT key, text_en, text_fr, kind FROM pub.message ORDER BY starts_at DESC, key LIMIT 1"

Private mPublic As IPublicDatabase

Public Function Create(ByVal database As IPublicDatabase) As IMessages
    Dim made As SqlMessages
    Set made = New SqlMessages
    made.Inject database
    Set Create = made
End Function

Friend Sub Inject(ByVal database As IPublicDatabase)
    Set mPublic = database
End Sub

Private Function IMessages_Current() As SiteMessageResponse
    Dim found As RDWeb.Rows
    Set found = mPublic.Database.Execute(SqlCurrent)
    If found.Count = 0 Then Exit Function

    Dim made As SiteMessageResponse
    Set made = New SiteMessageResponse
    made.key = found(1)("key")
    made.messageEN = found(1)("text_en")
    made.messageFR = found(1)("text_fr")
    made.kind = found(1)("kind")
    Set IMessages_Current = made
End Function
