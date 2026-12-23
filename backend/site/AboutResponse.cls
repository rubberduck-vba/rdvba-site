VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "AboutResponse"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "The JSON object GET /api/about answers: a member for each property."
'@Folder("Site.Responses")
'@ModuleDescription("The JSON object GET /api/about answers: a member for each property.")
'@Exposed
Option Explicit

'@Description("The site's version.")
Public Property Get Site() As String
    Site = Versions.SiteVersion
End Property

'@Description("The version of the RDCore platform the site runs on.")
Public Property Get Platform() As String
    Platform = Versions.PlatformVersion
End Property
