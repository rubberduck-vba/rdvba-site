VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "FakeClock"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
Attribute VB_Description = "A clock that says what a test tells it to."
'@Folder("SiteTests.Fakes")
'@ModuleDescription("A clock that says what a test tells it to.")
Option Explicit

Implements Site.IClock

Public Moment As Date

Private Property Get IClock_UtcNow() As Date
    IClock_UtcNow = Moment
End Property
