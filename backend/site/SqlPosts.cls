VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SqlPosts"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The blog's recent posts, from the database."
'@Folder("Site.Services")
'@ModuleDescription("The blog's recent posts, from the database.")
'@PredeclaredId
'@Exposed
Option Explicit

Implements IPosts

' A job of the server fills the table from the blog's feed: the site itself asks the blog nothing.
Private Const SqlLatest As String = _
    "SELECT title, url, posted_at FROM pub.blog_post ORDER BY posted_at DESC, url LIMIT 10"

Private mPublic As IPublicDatabase

Public Function Create(ByVal database As IPublicDatabase) As IPosts
    Dim made As SqlPosts
    Set made = New SqlPosts
    made.Inject database
    Set Create = made
End Function

Friend Sub Inject(ByVal database As IPublicDatabase)
    Set mPublic = database
End Sub

Private Function IPosts_Latest() As Collection
    Dim found As RDWeb.Rows
    Set found = mPublic.Database.Execute(SqlLatest)

    Dim posts As Collection
    Set posts = New Collection
    Dim i As Long
    For i = 1 To found.Count
        posts.Add PostOf(found(i))
    Next
    Set IPosts_Latest = posts
End Function

Private Function PostOf(ByVal row As RDWeb.Row) As PostResponse
    Dim made As PostResponse
    Set made = New PostResponse
    made.title = row("title")
    made.url = row("url")
    made.postedAt = Dates.Utc(row("posted_at"))
    Set PostOf = made
End Function
