Attribute VB_Name = "SwitchesTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

Private Function SwitchOf(ByVal key As String) As Site.SwitchResponse
    Dim found As Variant
    For Each found In Site.Switches.All
        If found.key = key Then Set SwitchOf = found
    Next
End Function

'@TestMethod("Switches")
Public Sub Downloads_AreOnByDefault()
    Assert.IsTrue SwitchOf("downloads").value
End Sub

'@TestMethod("Switches")
Public Sub Signups_AreOffByDefault()
    Assert.IsFalse SwitchOf("signups").value
End Sub

'@TestMethod("Switches")
Public Sub GitHub_IsOffByDefault()
    Assert.IsFalse SwitchOf("github").value
End Sub

'@TestMethod("Switches")
Public Sub EachSwitch_HasItsTextsInBothLanguages()
    Dim found As Variant
    For Each found In Site.Switches.All
        Assert.AreNotEqual "", found.titleEN
        Assert.AreNotEqual "", found.titleFR
        Assert.AreNotEqual "", found.userDescriptionEN
        Assert.AreNotEqual "", found.userDescriptionFR
        Assert.AreNotEqual "", found.userDescriptionEnabledEN
        Assert.AreNotEqual "", found.userDescriptionEnabledFR
    Next
End Sub
