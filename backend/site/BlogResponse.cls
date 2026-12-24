VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "BlogResponse"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "The blog's recent posts, as GET /api/blog/latest answers them."
'@Folder("Site.Responses")
'@ModuleDescription("The blog's recent posts, as GET /api/blog/latest answers them.")
'@Exposed
Option Explicit

' JSON has each member as it is written here.

'@VariableDescription("A PostResponse for each post, newest first.")
Public items As Collection
