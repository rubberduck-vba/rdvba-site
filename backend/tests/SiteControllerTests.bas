Attribute VB_Name = "SiteControllerTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

Private Function ControllerWith(ByVal message As Site.SiteMessageResponse) As Site.SiteController
    Dim messages As FakeMessages
    Set messages = New FakeMessages
    Set messages.Given = message
    Set ControllerWith = Site.SiteController.Create(New FakeSwitches, messages)
End Function

'@TestMethod("SiteMessage")
Public Sub SiteMessage_WithOne_AnswersIt()
    Dim given As Site.SiteMessageResponse
    Set given = New Site.SiteMessageResponse

    Dim answer As RDWeb.Result
    Set answer = ControllerWith(given).SiteMessage

    Assert.AreEqual 200&, answer.StatusCode
    Assert.AreSame given, answer.Body
End Sub

'@TestMethod("SiteMessage")
Public Sub SiteMessage_WithNone_IsNoContent()
    Assert.AreEqual 204&, ControllerWith(Nothing).SiteMessage.StatusCode
End Sub

'@TestMethod("SiteMessage")
Public Sub SiteMessage_WhenTheDatabaseIsOutOfReach_IsItsError_AndNotNoMessage()
    Dim controller As Site.SiteController
    Set controller = Site.SiteController.Create(New FakeSwitches, Site.SqlMessages.Create(New UnreachableDatabase))

    ' Only an error that leaves the action reaches the handler. Under On Error Resume Next, Err would keep one that the action had swallowed.
    On Error GoTo Failed
    Dim answer As RDWeb.Result
    Set answer = controller.SiteMessage
    Assert.Fail "the action answered, and raised no error"
    Exit Sub

Failed:
    Assert.AreEqual RDWeb.DataError.dataUnavailable, Err.Number
End Sub

'@TestMethod("SiteStatus")
Public Sub SiteStatus_GivesTheSwitchesOfItsService()
    Dim switches As FakeSwitches
    Set switches = New FakeSwitches
    Set switches.Given = New Collection

    Assert.AreSame switches.Given, Site.SiteController.Create(switches, New FakeMessages).SiteStatus.items
End Sub

'@TestMethod("SiteStatus")
Public Sub SiteStatus_WhenTheDatabaseIsOutOfReach_IsItsError_AndNotAnEmptyList()
    Dim controller As Site.SiteController
    Set controller = Site.SiteController.Create(Site.SqlSwitches.Create(New UnreachableDatabase), New FakeMessages)

    On Error GoTo Failed
    Dim answer As Site.SiteStatusResponse
    Set answer = controller.SiteStatus
    Assert.Fail "the action answered, and raised no error"
    Exit Sub

Failed:
    Assert.AreEqual RDWeb.DataError.dataUnavailable, Err.Number
End Sub
