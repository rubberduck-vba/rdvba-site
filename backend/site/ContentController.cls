VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "ContentController"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "Serves the texts of the site's pages."
'@Folder("Site.Controllers")
'@ModuleDescription("Serves the texts of the site's pages.")
'@Controller("api/content")
'@Exposed
Option Explicit

'@Description("The text of a page in a language, as HTML. A page or a language the site doesn't have is a 404.")
'@HttpGet("{page}/{lang}")
'@AllowAnonymous
Public Function PageText(ByVal page As String, ByVal lang As String) As RDWeb.Result
    Dim path As String
    path = Pages.PathOf(page, lang)
    If Len(path) = 0 Then
        Set PageText = RDWeb.Results.NotFound
    Else
        Set PageText = RDWeb.Results.Ok(JsonValue.Deserialize(ContentFiles.TextOf(path), New ContentResponse))
    End If
End Function
