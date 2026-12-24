Attribute VB_Name = "DefaultSwitchesTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

Private Function SwitchOf(ByVal key As String) As Site.SwitchResponse
    Dim found As Variant
    For Each found In Site.DefaultSwitches.Create.All
        If found.key = key Then Set SwitchOf = found
    Next
End Function

'@TestMethod("DefaultSwitches")
Public Sub Downloads_AreOnByDefault()
    Assert.IsTrue SwitchOf("downloads").value
End Sub

'@TestMethod("DefaultSwitches")
Public Sub Signups_AreOffByDefault()
    Assert.IsFalse SwitchOf("signups").value
End Sub

'@TestMethod("DefaultSwitches")
Public Sub GitHub_IsOffByDefault()
    Assert.IsFalse SwitchOf("github").value
End Sub

'@TestMethod("DefaultSwitches")
Public Sub EachSwitch_HasItsTextsInBothLanguages()
    Dim found As Variant
    For Each found In Site.DefaultSwitches.Create.All
        Assert.AreNotEqual "", found.titleEN
        Assert.AreNotEqual "", found.titleFR
        Assert.AreNotEqual "", found.userDescriptionEN
        Assert.AreNotEqual "", found.userDescriptionFR
        Assert.AreNotEqual "", found.userDescriptionEnabledEN
        Assert.AreNotEqual "", found.userDescriptionEnabledFR
    Next
End Sub

'@TestMethod("DefaultSwitches")
Public Sub IsOn_IsTheValueOfTheSwitch()
    Assert.IsTrue Site.DefaultSwitches.Create.IsOn("downloads")
    Assert.IsFalse Site.DefaultSwitches.Create.IsOn("signups")
End Sub

'@TestMethod("DefaultSwitches")
Public Sub IsOn_OfAKeyThereIsNot_IsOff()
    Assert.IsFalse Site.DefaultSwitches.Create.IsOn("no-such-switch")
End Sub
