VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "ContentResponse"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "The JSON object GET /api/content/{page}/{lang} answers."
'@Folder("Site.Responses")
'@ModuleDescription("The JSON object GET /api/content/{page}/{lang} answers.")
'@Exposed
Option Explicit

' the page's file has its version too, which this answer leaves out: a key that names no member is ignored.

'@VariableDescription("The page's text, as HTML.")
Public content As String
