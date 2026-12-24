VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "BlogController"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "Serves the blog's recent posts."
'@Folder("Site.Controllers")
'@ModuleDescription("Serves the blog's recent posts.")
'@Controller("api/blog")
'@PredeclaredId
'@Exposed
Option Explicit

Private mPosts As IPosts

'@Description("Makes the controller of a request, with the services Program.Run registered.")
Public Function Create(ByVal posts As IPosts) As BlogController
    Dim made As BlogController
    Set made = New BlogController
    made.Inject posts
    Set Create = made
End Function

Friend Sub Inject(ByVal posts As IPosts)
    Set mPosts = posts
End Sub

'@Description("The ten newest posts, newest first. With no post, the list is empty.")
'@HttpGet("latest")
'@AllowAnonymous
Public Function Latest() As BlogResponse
    Set Latest = New BlogResponse
    Set Latest.items = mPosts.Latest
End Function
