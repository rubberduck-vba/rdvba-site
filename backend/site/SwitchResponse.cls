VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SwitchResponse"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "A switch, as GET /api/admin/sitestatus answers it."
'@Folder("Site.Responses")
'@ModuleDescription("A switch, as GET /api/admin/sitestatus answers it.")
'@Exposed
Option Explicit

' JSON has each member as it is written here.
Public key As String
Public titleEN As String
Public titleFR As String

' what the pages say when the switch is off.
Public userDescriptionEN As String
Public userDescriptionFR As String

' what they say when it is on.
Public userDescriptionEnabledEN As String
Public userDescriptionEnabledFR As String

Public value As Boolean
