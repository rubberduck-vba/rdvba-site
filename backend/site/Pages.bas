Attribute VB_Name = "Pages"
Attribute VB_Description = "The pages whose texts the site serves."
'@Folder("Site")
'@ModuleDescription("The pages whose texts the site serves.")
Option Explicit

' The names of the pages, separated by a space. tools/Get-PageNames.ps1 reads this constant: a page is served and checked by adding its name here.
Public Const Names As String = "placeholder"

Private Const Languages As String = "en fr"

' The file of a page in a language, or an empty string when the site doesn't have it. The path is made of the names above, never of the ones given, which
' are only compared with them, exactly.
Public Function PathOf(ByVal page As String, ByVal lang As String) As String
    Dim folder As String
    folder = KnownOf(lang, Languages)
    Dim file As String
    file = KnownOf(page, Names)
    If Len(folder) > 0 And Len(file) > 0 Then PathOf = "content/" & folder & "/" & file & ".json"
End Function

Private Function KnownOf(ByVal given As String, ByVal known As String) As String
    Dim candidate As Variant
    For Each candidate In Split(known, " ")
        If StrComp(candidate, given, vbBinaryCompare) = 0 Then
            KnownOf = candidate
            Exit Function
        End If
    Next
End Function
