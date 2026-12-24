VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "FakeSwitches"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
Attribute VB_Description = "The switches a test gives."
'@Folder("SiteTests.Fakes")
'@ModuleDescription("The switches a test gives.")
Option Explicit

Implements Site.ISwitches

Public Given As Collection
Public KeyOn As String

Private Function ISwitches_All() As Collection
    Set ISwitches_All = Given
End Function

Private Function ISwitches_IsOn(ByVal key As String) As Boolean
    ISwitches_IsOn = (key = KeyOn)
End Function
