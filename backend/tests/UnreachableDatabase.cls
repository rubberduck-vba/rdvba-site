VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "UnreachableDatabase"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
Attribute VB_Description = "A database that can't be reached: the error RDWeb raises for one."
'@Folder("SiteTests.Fakes")
'@ModuleDescription("A database that can't be reached: the error RDWeb raises for one.")
Option Explicit

Implements Site.IPublicDatabase

Private Property Get IPublicDatabase_Database() As RDWeb.Database
    Err.Raise RDWeb.DataError.dataUnavailable, "RDWeb"
End Property
