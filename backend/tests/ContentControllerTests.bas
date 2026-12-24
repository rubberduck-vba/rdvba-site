Attribute VB_Name = "ContentControllerTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

'@TestMethod("PageText")
Public Sub PageText_OfAPageTheSiteHas_IsOkWithThePage()
    Dim pages As FakePages
    Set pages = New FakePages
    Set pages.Given = New Site.ContentResponse

    Dim answer As RDWeb.Result
    Set answer = Site.ContentController.Create(pages).PageText("faq", "fr")

    Assert.AreEqual 200&, answer.StatusCode
    Assert.AreSame pages.Given, answer.Body
    Assert.AreEqual "faq", pages.PageAsked
    Assert.AreEqual "fr", pages.LanguageAsked
End Sub

'@TestMethod("PageText")
Public Sub PageText_OfAPageTheSiteDoesNotHave_IsNotFound()
    Assert.AreEqual 404&, Site.ContentController.Create(New FakePages).PageText("faq", "fr").StatusCode
End Sub
