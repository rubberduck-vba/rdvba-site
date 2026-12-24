Attribute VB_Name = "ContentFilesTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

'@TestMethod("ContentFiles")
Public Sub ReleaseOf_AFullPath_IsThatFolder()
    Assert.AreEqual "/srv/release", Site.ContentFiles.ReleaseOf("/srv/release")
    Assert.AreEqual "C:\release", Site.ContentFiles.ReleaseOf("C:\release")
    Assert.AreEqual "c:/release", Site.ContentFiles.ReleaseOf("c:/release")
End Sub

'@TestMethod("ContentFiles")
Public Sub ReleaseOf_AnythingElse_IsAnErrorThatNamesTheSettingOnly()
    Dim value As Variant
    For Each value In Array("", " ", "marker", "./marker", "../marker", "C:marker", "\marker")
        Dim number As Long
        Dim description As String
        On Error Resume Next
        Site.ContentFiles.ReleaseOf value
        number = Err.Number
        description = Err.Description
        On Error GoTo 0

        Assert.AreEqual Site.ContentFiles.NotSet, number
        Assert.AreEqual "The setting SITE_RELEASE is not the full path of a folder.", description
    Next
End Sub
