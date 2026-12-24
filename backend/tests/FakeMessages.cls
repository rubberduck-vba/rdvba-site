VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "FakeMessages"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
Attribute VB_Description = "The message a test gives, or none."
'@Folder("SiteTests.Fakes")
'@ModuleDescription("The message a test gives, or none.")
Option Explicit

Implements Site.IMessages

Public Given As Site.SiteMessageResponse

Private Function IMessages_Current() As Site.SiteMessageResponse
    Set IMessages_Current = Given
End Function
