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

' JSON has each member as its property's name is written, and the site's JSON names start in lower case.

'@Description("The site's version.")
Public Property Get site() As String
    site = Versions.SiteVersion
End Property

'@Description("The version of the RDCore platform the site runs on.")
Public Property Get platform() As String
    platform = Versions.PlatformVersion
End Property
