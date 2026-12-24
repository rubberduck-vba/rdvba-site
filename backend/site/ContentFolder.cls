VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "ContentFolder"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The content that tools/Publish-Content.ps1 writes to the release's folder."
'@Folder("Site.Services")
'@ModuleDescription("The content that tools/Publish-Content.ps1 writes to the release's folder.")
'@PredeclaredId
'@Exposed
Option Explicit

Implements IContentStore

Private mOptions As ISiteOptions

Public Function Create(ByVal options As ISiteOptions) As IContentStore
    Dim made As ContentFolder
    Set made = New ContentFolder
    made.Inject options
    Set Create = made
End Function

Friend Sub Inject(ByVal options As ISiteOptions)
    Set mOptions = options
End Sub

' The path never has any part of a request in it. The published files are ASCII, so a file's length in bytes is its length in characters.
Private Function IContentStore_TextOf(ByVal path As String) As String
    Dim file As Integer
    file = FreeFile
    Open mOptions.ReleaseFolder & "/" & path For Input Access Read Shared As #file

    On Error GoTo CleanFail
    IContentStore_TextOf = Input(LOF(file), #file)
    Close #file
    Exit Function

CleanFail:
    Close #file
    Err.Raise Err.Number, Err.Source, Err.Description
End Function
