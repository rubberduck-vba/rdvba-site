VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "IContentStore"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The published content of the site."
'@Folder("Site.Services")
'@ModuleDescription("The published content of the site.")
'@Interface
'@PredeclaredId
'@Exposed
Option Explicit

'@Description("The text of a content file, by its path in the release.")
Public Function TextOf(ByVal path As String) As String
End Function
