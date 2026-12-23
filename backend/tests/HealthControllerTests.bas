Attribute VB_Name = "HealthControllerTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

'@TestMethod("Health")
Public Sub Health_IsUp()
    Dim controller As Site.HealthController
    Set controller = New Site.HealthController

    Assert.AreEqual "up", controller.Health
End Sub
