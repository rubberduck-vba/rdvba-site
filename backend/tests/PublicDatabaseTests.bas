Attribute VB_Name = "PublicDatabaseTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

'@TestMethod("PublicDatabase")
Public Sub CheckProvider_WithNone_IsAnErrorThatNamesTheSetting()
    Dim number As Long
    Dim description As String
    On Error Resume Next
    Site.PublicDatabase.CheckProvider ""
    number = Err.Number
    description = Err.Description
    On Error GoTo 0

    Assert.AreEqual Site.PublicDatabaseError.DatabaseNotSet, number
    Assert.AreEqual "The setting RDWeb:Data:open:Provider is missing: the site needs its database.", description
End Sub

'@TestMethod("PublicDatabase")
Public Sub CheckProvider_WithOne_IsNoError()
    Dim number As Long
    On Error Resume Next
    Site.PublicDatabase.CheckProvider "PostgreSQL"
    number = Err.Number
    On Error GoTo 0

    Assert.AreEqual 0&, number
End Sub
