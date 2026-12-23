Attribute VB_Name = "ContentFiles"
Attribute VB_Description = "Reads the files that tools/Publish-Content.ps1 writes."
'@Folder("Site")
'@ModuleDescription("Reads the files that tools/Publish-Content.ps1 writes.")
Option Explicit

' Everything in such a file is ASCII, so its length in bytes is its length in characters. The path is relative to the folder the host is started from, and
' never has any part of a request in it.
Public Function TextOf(ByVal path As String) As String
    Dim file As Integer
    file = FreeFile
    Open path For Input Access Read Shared As #file
    TextOf = Input(LOF(file), #file)
    Close #file
End Function
