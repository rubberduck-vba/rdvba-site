VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "PublicDatabase"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The database as a visitor may read it, from the host's configuration."
'@Folder("Site.Services")
'@ModuleDescription("The database as a visitor may read it, from the host's configuration.")
'@PredeclaredId
'@Exposed
Option Explicit

Implements IPublicDatabase

' The host's configuration says how to reach it, and as which user: one that can read what is published, and nothing else.
Private Const DatabaseName As String = "open"
Private Const Setting As String = "RDWeb:Data:" & DatabaseName & ":Provider"

' The error of a host that has no such database.
Public Enum PublicDatabaseError
    DatabaseNotSet = 1002
End Enum

Public Function Create() As IPublicDatabase
    Set Create = New PublicDatabase
End Function

'@Description("Raises an error when the host has no such database. It connects to nothing.")
Public Sub Check(ByVal configuration As RDWeb.Configuration)
    CheckProvider configuration.Item(Setting)
End Sub

' The host checks the other settings of a database that has a provider. The error names the setting, and no value.
Public Sub CheckProvider(ByVal provider As String)
    If Len(provider) = 0 Then
        Err.Raise DatabaseNotSet, "PublicDatabase", "The setting " & Setting & " is missing: the site needs its database."
    End If
End Sub

Private Property Get IPublicDatabase_Database() As RDWeb.Database
    Set IPublicDatabase_Database = RDWeb.Databases.Item(DatabaseName)
End Property
