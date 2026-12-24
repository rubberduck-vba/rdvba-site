VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SystemClock"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The server's clock."
'@Folder("Site.Services")
'@ModuleDescription("The server's clock.")
'@PredeclaredId
'@Exposed
Option Explicit

Implements IClock

Public Function Create() As IClock
    Set Create = New SystemClock
End Function

' The host runs with TZ=UTC (deploy/README.md), which makes Now a time in UTC.
Private Property Get IClock_UtcNow() As Date
    IClock_UtcNow = Now
End Property
