VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "AboutController"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "Says which versions the site runs."
'@Folder("Site.Controllers")
'@ModuleDescription("Says which versions the site runs.")
'@Controller("api")
'@Exposed
Option Explicit

'@Description("The site's version, and the version of the RDCore platform that runs it.")
'@HttpGet("about")
'@AllowAnonymous
Public Function About() As AboutResponse
    Set About = New AboutResponse
End Function
