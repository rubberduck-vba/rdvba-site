VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "FakeContentStore"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
Attribute VB_Description = "Content with no file: one text, whatever the path."
'@Folder("SiteTests.Fakes")
'@ModuleDescription("Content with no file: one text, whatever the path.")
Option Explicit

Implements Site.IContentStore

Public Text As String
Public PathAsked As String

Private Function IContentStore_TextOf(ByVal path As String) As String
    PathAsked = path
    IContentStore_TextOf = Text
End Function
