VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "IPages"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The texts of the site's pages."
'@Folder("Site.Services")
'@ModuleDescription("The texts of the site's pages.")
'@Interface
'@PredeclaredId
'@Exposed
Option Explicit

'@Description("The text of a page in a language, or Nothing for a page or a language the site doesn't have.")
Public Function Find(ByVal page As String, ByVal lang As String) As ContentResponse
End Function
