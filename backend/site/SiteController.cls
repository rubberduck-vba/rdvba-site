VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SiteController"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "Says what state the site is in: its switches, and its message."
'@Folder("Site.Controllers")
'@ModuleDescription("Says what state the site is in: its switches, and its message.")
'@Controller("api/admin")
'@PredeclaredId
'@Exposed
Option Explicit

Private mSwitches As ISwitches
Private mMessages As IMessages

'@Description("Makes the controller of a request, with the services Program.Run registered.")
Public Function Create(ByVal switches As ISwitches, ByVal messages As IMessages) As SiteController
    Dim made As SiteController
    Set made = New SiteController
    made.Inject switches, messages
    Set Create = made
End Function

Friend Sub Inject(ByVal switches As ISwitches, ByVal messages As IMessages)
    Set mSwitches = switches
    Set mMessages = messages
End Sub

'@Description("The site's switches, with the texts the pages show for each.")
'@HttpGet("sitestatus")
'@AllowAnonymous
Public Function SiteStatus() As SiteStatusResponse
    Set SiteStatus = New SiteStatusResponse
    Set SiteStatus.items = mSwitches.All
End Function

'@Description("The message that shows at this moment. With none, the answer is a 204.")
'@HttpGet("sitemessage")
'@AllowAnonymous
Public Function SiteMessage() As RDWeb.Result
    Dim current As SiteMessageResponse
    Set current = mMessages.Current

    If current Is Nothing Then
        Set SiteMessage = RDWeb.Results.NoContent
    Else
        Set SiteMessage = RDWeb.Results.Ok(current)
    End If
End Function
