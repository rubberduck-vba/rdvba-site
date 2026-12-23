VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "HealthController"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "Answers that the backend is up."
'@Folder("Site.Controllers")
'@ModuleDescription("Answers that the backend is up.")
'@Controller("api")
'@Exposed
Option Explicit

'@Description("Answers up: the host reached the program, and a machine ran it.")
'@HttpGet("health")
'@AllowAnonymous
Public Function Health() As String
    Health = "up"
End Function
