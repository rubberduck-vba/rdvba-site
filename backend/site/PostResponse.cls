VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "PostResponse"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "A post of the blog, as GET /api/blog/latest answers it."
'@Folder("Site.Responses")
'@ModuleDescription("A post of the blog, as GET /api/blog/latest answers it.")
'@Exposed
Option Explicit

' JSON has each member as it is written here.
Public title As String
Public url As String

'@VariableDescription("In UTC, as ISO 8601.")
Public postedAt As String
