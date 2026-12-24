Attribute VB_Name = "PagesTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

'@TestMethod("Pages")
Public Sub PathOf_APageInEachLanguage_IsItsFile()
    Dim page As Variant
    For Each page In Split(Site.Pages.Names, " ")
        Assert.AreEqual "content/en/" & page & ".json", Site.Pages.PathOf(page, "en")
        Assert.AreEqual "content/fr/" & page & ".json", Site.Pages.PathOf(page, "fr")
    Next
End Sub

'@TestMethod("Pages")
Public Sub PathOf_AnotherPage_IsNothing()
    Dim page As String
    page = Split(Site.Pages.Names, " ")(0)

    Dim other As Variant
    For Each other In Array("", " ", Site.Pages.Names & " ", UCase$(page), page & " ", page & ".json", "en", "..", "../message", "..\message", _
        "../en/" & page, "/etc/passwd", "C:\Windows\win.ini", "\\server\share", "CON", "NUL", page & vbNullChar, String$(100000, "a"))
        Assert.AreEqual "", Site.Pages.PathOf(other, "en")
    Next
End Sub

'@TestMethod("Pages")
Public Sub PathOf_AnotherLanguage_IsNothing()
    Dim page As String
    page = Split(Site.Pages.Names, " ")(0)

    Dim other As Variant
    For Each other In Array("", " ", "EN", "de", "fr-CA", "en fr", "..", "../en", "en/..", "NUL", page)
        Assert.AreEqual "", Site.Pages.PathOf(page, other)
    Next
End Sub
