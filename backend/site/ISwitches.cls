VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "ISwitches"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The switches that turn parts of the site on and off."
'@Folder("Site.Services")
'@ModuleDescription("The switches that turn parts of the site on and off.")
'@Interface
'@PredeclaredId
'@Exposed
Option Explicit

'@Description("A SwitchResponse for each switch.")
Public Function All() As Collection
End Function

'@Description("Whether the switch of that key is on. A key there is no switch for is off.")
Public Function IsOn(ByVal key As String) As Boolean
End Function
