Attribute VB_Name = "SystemClockTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

'@TestMethod("UtcNow")
Public Sub UtcNow_IsThisMoment()
    Dim clock As Site.IClock
    Set clock = Site.SystemClock.Create

    Dim before As Date
    before = Now
    Dim told As Date
    told = clock.UtcNow

    Assert.IsTrue before <= told And told <= Now
End Sub
