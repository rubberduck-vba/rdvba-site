VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "IPublicDatabase"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The database as a visitor may read it: what is published, and nothing else."
'@Folder("Site.Services")
'@ModuleDescription("The database as a visitor may read it: what is published, and nothing else.")
'@Interface
'@PredeclaredId
'@Exposed
Option Explicit

'@Description("The database, which a service runs its SQL on.")
Public Property Get Database() As RDWeb.Database
End Property
