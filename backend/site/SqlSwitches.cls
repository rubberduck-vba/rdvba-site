VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SqlSwitches"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The site's switches, from the database."
'@Folder("Site.Services")
'@ModuleDescription("The site's switches, from the database.")
'@PredeclaredId
'@Exposed
Option Explicit

Implements ISwitches

Private Const SqlAll As String = _
    "SELECT key, is_on, title_en, title_fr, off_en, off_fr, on_en, on_fr FROM pub.switch ORDER BY key"

Private Const SqlIsOn As String = _
    "SELECT is_on FROM pub.switch WHERE key = @Key"

Private mPublic As IPublicDatabase

Public Function Create(ByVal database As IPublicDatabase) As ISwitches
    Dim made As SqlSwitches
    Set made = New SqlSwitches
    made.Inject database
    Set Create = made
End Function

Friend Sub Inject(ByVal database As IPublicDatabase)
    Set mPublic = database
End Sub

Private Function ISwitches_All() As Collection
    Dim found As RDWeb.Rows
    Set found = mPublic.Database.Execute(SqlAll)

    Dim switches As Collection
    Set switches = New Collection
    Dim i As Long
    For i = 1 To found.Count
        switches.Add SwitchOf(found(i))
    Next
    Set ISwitches_All = switches
End Function

' A key with no row is off.
Private Function ISwitches_IsOn(ByVal key As String) As Boolean
    Dim values As Object
    Set values = CreateObject("Scripting.Dictionary")
    values("Key") = key

    Dim found As RDWeb.Rows
    Set found = mPublic.Database.Execute(SqlIsOn, values)
    If found.Count = 1 Then ISwitches_IsOn = found(1)("is_on")
End Function

Private Function SwitchOf(ByVal row As RDWeb.Row) As SwitchResponse
    Dim made As SwitchResponse
    Set made = New SwitchResponse
    made.key = row("key")
    made.value = row("is_on")
    made.titleEN = row("title_en")
    made.titleFR = row("title_fr")
    made.userDescriptionEN = row("off_en")
    made.userDescriptionFR = row("off_fr")
    made.userDescriptionEnabledEN = row("on_en")
    made.userDescriptionEnabledFR = row("on_fr")
    Set SwitchOf = made
End Function
