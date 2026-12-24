VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "FakePages"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
Attribute VB_Description = "Pages with no content: one answer, whatever the page."
'@Folder("SiteTests.Fakes")
'@ModuleDescription("Pages with no content: one answer, whatever the page.")
Option Explicit

Implements Site.IPages

Public Given As Site.ContentResponse
Public PageAsked As String
Public LanguageAsked As String

Private Function IPages_Find(ByVal page As String, ByVal lang As String) As Site.ContentResponse
    PageAsked = page
    LanguageAsked = lang
    Set IPages_Find = Given
End Function
