VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "DownloadResponse"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = True
Attribute VB_Description = "A version of a file, as GET /api/downloads/categories answers it."
'@Folder("Site.Responses")
'@ModuleDescription("A version of a file, as GET /api/downloads/categories answers it.")
'@Exposed
Option Explicit

' JSON has each member as it is written here.
Public title As String
Public titleFR As String
Public descriptionEN As String
Public descriptionFR As String
Public version As String

'@VariableDescription("The day of the release, at midnight UTC. Left empty, it is null in the JSON: nobody knows the day.")
Public avlbSinceDate As Variant

Public downloadAssetExternalUrl As String
Public downloadFileName As String

'@VariableDescription("In bytes.")
Public size As LongLong
Public sha256 As String
