Attribute VB_Name = "SiteMessagesTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

Private Const Text As String = "{'key':'k','messageEN':'Hello','messageFR':'All\u00f4','type':'info','icon':'i'," & _
    "'activation':'2026-01-31T08:05:09','expiration':'2026-02-28T23:59:59'}"

Private Function StoreWithTheMessage() As FakeContentStore
    Dim store As FakeContentStore
    Set store = New FakeContentStore
    store.Text = Replace(Text, "'", """")
    Set StoreWithTheMessage = store
End Function

'@TestMethod("SiteMessages")
Public Sub Current_KeepsTheTextsOfTheMessage()
    Dim answer As Object
    Set answer = Site.SiteMessages.Create(StoreWithTheMessage, New FakeClock).Current

    Assert.AreEqual "k", answer.Item("key")
    Assert.AreEqual "Hello", answer.Item("messageEN")
    Assert.AreEqual "All" & ChrW$(&HF4), answer.Item("messageFR")
    Assert.AreEqual "info", answer.Item("type")
    Assert.AreEqual "i", answer.Item("icon")
End Sub

'@TestMethod("SiteMessages")
Public Sub Current_WritesTheDatesInUtc()
    Dim answer As Object
    Set answer = Site.SiteMessages.Create(StoreWithTheMessage, New FakeClock).Current

    Assert.AreEqual "2026-01-31T08:05:09Z", answer.Item("activation")
    Assert.AreEqual "2026-02-28T23:59:59Z", answer.Item("expiration")
End Sub

'@TestMethod("SiteMessages")
Public Sub Current_ReadsThePublishedMessage()
    Dim store As FakeContentStore
    Set store = StoreWithTheMessage
    Site.SiteMessages.Create(store, New FakeClock).Current

    Assert.AreEqual "content/message.json", store.PathAsked
End Sub
