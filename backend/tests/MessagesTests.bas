Attribute VB_Name = "MessagesTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

Private Const Text As String = "{'key':'k','messageEN':'Hello','messageFR':'All\u00f4','type':'info','icon':'i'," & _
    "'activation':'2026-01-31T08:05:09','expiration':'2026-02-28T23:59:59'}"

Private Function AnswerAt(ByVal moment As Date) As Object
    Set AnswerAt = Site.Messages.AnswerOf(Replace(Text, "'", """"), moment)
End Function

'@TestMethod("Messages")
Public Sub AnswerOf_KeepsTheTextsOfTheMessage()
    Dim answer As Object
    Set answer = AnswerAt(#2/1/2026#)

    Assert.AreEqual "k", answer.Item("key")
    Assert.AreEqual "Hello", answer.Item("messageEN")
    Assert.AreEqual "All" & ChrW$(&HF4), answer.Item("messageFR")
    Assert.AreEqual "info", answer.Item("type")
    Assert.AreEqual "i", answer.Item("icon")
End Sub

'@TestMethod("Messages")
Public Sub AnswerOf_WritesTheDatesInUtc()
    Dim answer As Object
    Set answer = AnswerAt(#2/1/2026#)

    Assert.AreEqual "2026-01-31T08:05:09Z", answer.Item("activation")
    Assert.AreEqual "2026-02-28T23:59:59Z", answer.Item("expiration")
End Sub

'@TestMethod("Messages")
Public Sub AnswerOf_SaysWhetherTheMessageShows()
    Assert.IsFalse AnswerAt(#1/31/2026#).Item("show")
    Assert.IsTrue AnswerAt(#2/1/2026#).Item("show")
    Assert.IsFalse AnswerAt(#3/1/2026#).Item("show")
End Sub

'@TestMethod("Messages")
Public Sub IsShown_FromTheActivation_UntilTheExpiration()
    Assert.IsTrue Site.Messages.IsShown(#1/1/2026#, #1/2/2026#, #1/1/2026#)
    Assert.IsFalse Site.Messages.IsShown(#1/1/2026#, #1/2/2026#, #1/2/2026#)
End Sub
