VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "IPosts"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The blog's recent posts."
'@Folder("Site.Services")
'@ModuleDescription("The blog's recent posts.")
'@Interface
'@PredeclaredId
'@Exposed
Option Explicit

'@Description("The ten newest posts, newest first, each a PostResponse.")
Public Function Latest() As Collection
End Function
