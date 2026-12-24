VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "ContentController"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "Serves the texts of the site's pages."
'@Folder("Site.Controllers")
'@ModuleDescription("Serves the texts of the site's pages.")
'@Controller("api/content")
'@PredeclaredId
'@Exposed
Option Explicit

Private mPages As IPages

'@Description("Makes the controller of a request, with the service Program.Run registered.")
Public Function Create(ByVal pages As IPages) As ContentController
    Dim made As ContentController
    Set made = New ContentController
    made.Inject pages
    Set Create = made
End Function

Friend Sub Inject(ByVal pages As IPages)
    Set mPages = pages
End Sub

'@Description("The text of a page in a language, as HTML. A page or a language the site doesn't have is a 404.")
'@HttpGet("{page}/{lang}")
'@AllowAnonymous
Public Function PageText(ByVal page As String, ByVal lang As String) As RDWeb.Result
    Dim found As ContentResponse
    Set found = mPages.Find(page, lang)

    If found Is Nothing Then
        Set PageText = RDWeb.Results.NotFound
    Else
        Set PageText = RDWeb.Results.Ok(found)
    End If
End Function
