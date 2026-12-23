VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SiteStatusResponse"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "The JSON object GET /api/admin/sitestatus answers."
'@Folder("Site.Responses")
'@ModuleDescription("The JSON object GET /api/admin/sitestatus answers.")
'@Exposed
Option Explicit

'@VariableDescription("A SwitchResponse for each switch.")
Public items As Collection
