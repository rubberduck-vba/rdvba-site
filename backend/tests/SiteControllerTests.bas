Attribute VB_Name = "SiteControllerTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

Private Const Message As String = "{'type':'info','activation':'2026-01-31T08:00:00','expiration':'2026-02-28T20:00:00'}"

' The controller of a request made at a moment: the site's own message service, over a fake store and a fake clock.
Private Function ControllerAt(ByVal moment As Date) As Site.SiteController
    Dim store As FakeContentStore
    Set store = New FakeContentStore
    store.Text = Replace(Message, "'", """")

    Dim clock As FakeClock
    Set clock = New FakeClock
    clock.Moment = moment

    Set ControllerAt = Site.SiteController.Create(New FakeSwitches, Site.SiteMessages.Create(store, clock))
End Function

'@TestMethod("SiteMessage")
Public Sub SiteMessage_BeforeItsActivation_DoesNotShow()
    Assert.IsFalse ControllerAt(#1/31/2026 7:59:59 AM#).SiteMessage.Item("show")
End Sub

'@TestMethod("SiteMessage")
Public Sub SiteMessage_FromItsActivation_Shows()
    Assert.IsTrue ControllerAt(#1/31/2026 8:00:00 AM#).SiteMessage.Item("show")
End Sub

'@TestMethod("SiteMessage")
Public Sub SiteMessage_UntilItsExpiration_Shows()
    Assert.IsTrue ControllerAt(#2/28/2026 7:59:59 PM#).SiteMessage.Item("show")
End Sub

'@TestMethod("SiteMessage")
Public Sub SiteMessage_AtItsExpiration_NoLongerShows()
    Assert.IsFalse ControllerAt(#2/28/2026 8:00:00 PM#).SiteMessage.Item("show")
End Sub

'@TestMethod("SiteStatus")
Public Sub SiteStatus_GivesTheSwitchesOfItsService()
    Dim switches As FakeSwitches
    Set switches = New FakeSwitches
    Set switches.Given = New Collection

    Dim controller As Site.SiteController
    Set controller = Site.SiteController.Create(switches, Site.SiteMessages.Create(New FakeContentStore, New FakeClock))

    Assert.AreSame switches.Given, controller.SiteStatus.items
End Sub
