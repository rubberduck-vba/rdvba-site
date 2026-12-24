VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "ISiteOptions"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The settings of the site."
'@Folder("Site.Services")
'@ModuleDescription("The settings of the site.")
'@Interface
'@PredeclaredId
'@Exposed
Option Explicit

'@Description("The full path of the folder the release was published to.")
Public Property Get ReleaseFolder() As String
End Property
