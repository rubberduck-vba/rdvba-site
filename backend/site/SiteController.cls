VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SiteController"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "Says what state the site is in: its switches, and its message."
'@Folder("Site.Controllers")
'@ModuleDescription("Says what state the site is in: its switches, and its message.")
'@Controller("api/admin")
'@Exposed
Option Explicit

'@Description("The site's switches, with the texts the pages show for each.")
'@HttpGet("sitestatus")
'@AllowAnonymous
Public Function SiteStatus() As SiteStatusResponse
    Set SiteStatus = New SiteStatusResponse
    Set SiteStatus.items = Switches.All
End Function

'@Description("The site's message, and whether it shows at this moment.")
'@HttpGet("sitemessage")
'@AllowAnonymous
Public Function SiteMessage() As Object
    Set SiteMessage = Messages.AnswerOf(ContentFiles.TextOf(Messages.Path), Now)
End Function
