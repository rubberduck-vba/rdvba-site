Attribute VB_Name = "SiteOptionsTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

'@TestMethod("SiteOptions")
Public Sub FromFolder_AFullPath_IsTheReleaseFolder()
    Assert.AreEqual "/srv/release", Site.SiteOptions.FromFolder("/srv/release").ReleaseFolder
    Assert.AreEqual "C:\release", Site.SiteOptions.FromFolder("C:\release").ReleaseFolder
    Assert.AreEqual "c:/release", Site.SiteOptions.FromFolder("c:/release").ReleaseFolder
End Sub

'@TestMethod("SiteOptions")
Public Sub FromFolder_AnythingElse_IsAnErrorThatNamesTheSettingOnly()
    Dim value As Variant
    For Each value In Array("", " ", "marker", "./marker", "../marker", "C:marker", "\marker")
        Dim number As Long
        Dim description As String
        On Error Resume Next
        Site.SiteOptions.FromFolder value
        number = Err.Number
        description = Err.Description
        On Error GoTo 0

        Assert.AreEqual Site.SiteOptionsError.ReleaseFolderNotSet, number
        Assert.AreEqual "The setting SITE_RELEASE is not the full path of a folder.", description
    Next
End Sub
