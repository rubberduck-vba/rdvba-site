VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "IDownloads"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The files the site offers."
'@Folder("Site.Services")
'@ModuleDescription("The files the site offers.")
'@Interface
'@PredeclaredId
'@Exposed
Option Explicit

'@Description("The categories, each a DownloadCategoryResponse with its published files.")
Public Function Published() As Collection
End Function

'@Description("The address of the newest published version of a file; empty when there is none.")
Public Function LinkOf(ByVal fileName As String) As String
End Function
