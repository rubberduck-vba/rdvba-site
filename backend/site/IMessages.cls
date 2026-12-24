VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "IMessages"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The message that every page of the site shows."
'@Folder("Site.Services")
'@ModuleDescription("The message that every page of the site shows.")
'@Interface
'@PredeclaredId
'@Exposed
Option Explicit

'@Description("The message as the site's JSON has it, and whether it shows at this moment.")
Public Function Current() As Object
End Function
