VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "FakeDownloads"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
Attribute VB_Description = "The files a test gives: one list, and one address whatever the file."
'@Folder("SiteTests.Fakes")
'@ModuleDescription("The files a test gives: one list, and one address whatever the file.")
Option Explicit

Implements Site.IDownloads

Public Given As Collection
Public Link As String
Public FileAsked As String

Private Function IDownloads_Published() As Collection
    Set IDownloads_Published = Given
End Function

Private Function IDownloads_LinkOf(ByVal fileName As String) As String
    FileAsked = fileName
    IDownloads_LinkOf = Link
End Function
