VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "DownloadCategoryResponse"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "A category of files, as GET /api/downloads/categories answers it."
'@Folder("Site.Responses")
'@ModuleDescription("A category of files, as GET /api/downloads/categories answers it.")
'@Exposed
Option Explicit

' JSON has each member as it is written here.
Public key As String
Public title As String
Public titleFR As String
Public descriptionEN As String
Public descriptionFR As String

'@VariableDescription("A DownloadResponse for each published version of a file.")
Public downloadItems As Collection
