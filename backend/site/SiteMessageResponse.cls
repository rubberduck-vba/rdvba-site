VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SiteMessageResponse"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "The site's message, as GET /api/admin/sitemessage answers it."
'@Folder("Site.Responses")
'@ModuleDescription("The site's message, as GET /api/admin/sitemessage answers it.")
'@Exposed
Option Explicit

' JSON has each member as it is written here.
Public key As String
Public messageEN As String
Public messageFR As String

'@VariableDescription("info, success, warning or danger.")
Public kind As String
