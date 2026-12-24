VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "IClock"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "Tells the time."
'@Folder("Site.Services")
'@ModuleDescription("Tells the time.")
'@Interface
'@PredeclaredId
'@Exposed
Option Explicit

'@Description("The date and time, in UTC.")
Public Property Get UtcNow() As Date
End Property
