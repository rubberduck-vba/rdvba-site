VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SiteOptions"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The settings of the site, from the host's configuration."
'@Folder("Site.Services")
'@ModuleDescription("The settings of the site, from the host's configuration.")
'@PredeclaredId
'@Exposed
Option Explicit

Implements ISiteOptions

Private Const Setting As String = "SITE_RELEASE"

' The error of a release's folder that isn't set, or isn't a full path.
Public Enum SiteOptionsError
    ReleaseFolderNotSet = 1001
End Enum

Private mReleaseFolder As String

Public Function Create(ByVal configuration As RDWeb.Configuration) As ISiteOptions
    Set Create = FromFolder(configuration.Item(Setting))
End Function

' Only a full path is taken: the folder a relative one names would depend on where the program was built. The error names the setting, never its value.
Public Function FromFolder(ByVal folder As String) As ISiteOptions
    If Not (folder Like "/*" Or folder Like "[A-Za-z]:[\/]*") Then
        Err.Raise ReleaseFolderNotSet, "SiteOptions", "The setting " & Setting & " is not the full path of a folder."
    End If

    Dim made As SiteOptions
    Set made = New SiteOptions
    made.Inject folder
    Set FromFolder = made
End Function

Friend Sub Inject(ByVal folder As String)
    mReleaseFolder = folder
End Sub

Private Property Get ISiteOptions_ReleaseFolder() As String
    ISiteOptions_ReleaseFolder = mReleaseFolder
End Property
