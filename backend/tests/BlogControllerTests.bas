Attribute VB_Name = "BlogControllerTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

Private Function PostsOf(ByVal given As Collection) As FakePosts
    Set PostsOf = New FakePosts
    Set PostsOf.Given = given
End Function

'@TestMethod("Latest")
Public Sub Latest_GivesThePostsOfItsService()
    Dim given As Collection
    Set given = New Collection
    given.Add New Site.PostResponse

    Assert.AreSame given, Site.BlogController.Create(PostsOf(given)).Latest.items
End Sub

'@TestMethod("Latest")
Public Sub Latest_WithNoPost_IsAnEmptyList()
    Dim given As Collection
    Set given = New Collection

    Assert.AreSame given, Site.BlogController.Create(PostsOf(given)).Latest.items
End Sub

'@TestMethod("Latest")
Public Sub Latest_WhenTheDatabaseIsOutOfReach_IsItsError_AndNotAnEmptyList()
    Dim controller As Site.BlogController
    Set controller = Site.BlogController.Create(Site.SqlPosts.Create(New UnreachableDatabase))

    ' Only an error that leaves the action reaches the handler. Under On Error Resume Next, Err would keep one that the action had swallowed.
    On Error GoTo Failed
    Dim answer As Site.BlogResponse
    Set answer = controller.Latest
    Assert.Fail "the action answered, and raised no error"
    Exit Sub

Failed:
    Assert.AreEqual RDWeb.DataError.dataUnavailable, Err.Number
End Sub
