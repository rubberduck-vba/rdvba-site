Attribute VB_Name = "ContentFiles"
Attribute VB_Description = "Reads the files that tools/Publish-Content.ps1 writes."
'@Folder("Site")
'@ModuleDescription("Reads the files that tools/Publish-Content.ps1 writes.")
Option Explicit

' The environment variable of the host's process that gives the folder of the release, where tools/Publish-Content.ps1 writes the content folder.
Private Const Setting As String = "SITE_RELEASE"

' The error of a release's folder that isn't set, or isn't a full path.
Public Const NotSet As Long = 1001

' The text of a file, by its path in the release, which never has any part of a request in it. Everything in such a file is ASCII, so its length in bytes is
' its length in characters.
Public Function TextOf(ByVal path As String) As String
    Dim full As String
    full = ReleaseOf(Environ$(Setting)) & "/" & path
    Dim file As Integer
    file = FreeFile
    Open full For Input Access Read Shared As #file
    TextOf = Input(LOF(file), #file)
    Close #file
End Function

' The folder that the setting's value names. RD-VBA reads a relative path from the folder the program was built in when that folder exists, and from another
' one when it doesn't, so only a full path is taken. The answer to the request has the error's text: it names the setting, and never its value.
Public Function ReleaseOf(ByVal value As String) As String
    If Not (value Like "/*" Or value Like "[A-Za-z]:[\/]*") Then
        Err.Raise NotSet, "ContentFiles", "The setting " & Setting & " is not the full path of a folder."
    End If
    ReleaseOf = value
End Function
