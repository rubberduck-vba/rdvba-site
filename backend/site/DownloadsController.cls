VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "DownloadsController"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "Serves the files the site offers. While the switch is off, there are none."
'@Folder("Site.Controllers")
'@ModuleDescription("Serves the files the site offers. While the switch is off, there are none.")
'@Controller("api/downloads")
'@PredeclaredId
'@Exposed
Option Explicit

Private Const SwitchKey As String = "downloads"

Private mDownloads As IDownloads
Private mSwitches As ISwitches

'@Description("Makes the controller of a request, with the services Program.Run registered.")
Public Function Create(ByVal downloads As IDownloads, ByVal switches As ISwitches) As DownloadsController
    Dim made As DownloadsController
    Set made = New DownloadsController
    made.Inject downloads, switches
    Set Create = made
End Function

Friend Sub Inject(ByVal downloads As IDownloads, ByVal switches As ISwitches)
    Set mDownloads = downloads
    Set mSwitches = switches
End Sub

'@Description("The categories and their published files.")
'@HttpGet("categories")
'@AllowAnonymous
Public Function Categories() As RDWeb.Result
    If mSwitches.IsOn(SwitchKey) Then
        Set Categories = RDWeb.Results.Ok(mDownloads.Published)
    Else
        Set Categories = RDWeb.Results.NotFound
    End If
End Function

'@Description("Sends the visitor to the newest published version of a file. A file the site doesn't offer is a 404.")
'@HttpGet("item/{file}")
'@AllowAnonymous
Public Function Latest(ByVal file As String) As RDWeb.Result
    Dim link As String
    If mSwitches.IsOn(SwitchKey) Then link = mDownloads.LinkOf(file)

    If Len(link) = 0 Then
        Set Latest = RDWeb.Results.NotFound
    Else
        Set Latest = RDWeb.Results.Redirect(link)
    End If
End Function
