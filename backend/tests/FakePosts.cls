VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "FakePosts"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
Attribute VB_Description = "The posts a test gives."
'@Folder("SiteTests.Fakes")
'@ModuleDescription("The posts a test gives.")
Option Explicit

Implements Site.IPosts

Public Given As Collection

Private Function IPosts_Latest() As Collection
    Set IPosts_Latest = Given
End Function
