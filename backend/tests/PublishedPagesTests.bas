Attribute VB_Name = "PublishedPagesTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

Private Function StoreWithAPage() As FakeContentStore
    Dim store As FakeContentStore
    Set store = New FakeContentStore
    store.Text = Replace("{'version':'1.0','content':'<p>Text</p>'}", "'", """")
    Set StoreWithAPage = store
End Function

' The name of a page the site has.
Private Function KnownPage() As String
    KnownPage = Split(Site.Pages.Names, " ")(0)
End Function

'@TestMethod("PublishedPages")
Public Sub Find_APageTheSiteHas_IsTheContentOfItsFile()
    Dim store As FakeContentStore
    Set store = StoreWithAPage

    Assert.AreEqual "<p>Text</p>", Site.PublishedPages.Create(store).Find(KnownPage, "fr").content
    Assert.AreEqual "content/fr/" & KnownPage & ".json", store.PathAsked
End Sub

'@TestMethod("PublishedPages")
Public Sub Find_APageTheSiteDoesNotHave_IsNothing_AndReadsNoFile()
    Dim store As FakeContentStore
    Set store = StoreWithAPage

    Assert.IsNothing Site.PublishedPages.Create(store).Find("no-such-page", "fr")
    Assert.AreEqual "", store.PathAsked
End Sub
